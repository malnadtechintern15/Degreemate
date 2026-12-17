<?php
/**
 * DegreeMate - Important Questions & Answers Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allCourses = $pdo->query('SELECT id, course_code, course_name FROM courses ORDER BY course_code ASC')->fetchAll();
$difficulties = ['Easy', 'Medium', 'Hard'];
$statuses = ['Published', 'Draft'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('important_qa.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id           = (int)($_POST['id'] ?? 0);
        $courseId     = (int)($_POST['course_id'] ?? 0);
        $semesterId   = (int)($_POST['semester_id'] ?? 0);
        $subjectId    = (int)($_POST['subject_id'] ?? 0);
        $unitName     = trim((string)($_POST['unit_name'] ?? ''));
        $question     = trim((string)($_POST['question'] ?? ''));
        $answer       = trim((string)($_POST['answer'] ?? ''));
        $marks        = max(1, min(100, (int)($_POST['marks_weightage'] ?? 5)));
        $difficulty   = in_array($_POST['difficulty'] ?? '', $difficulties, true) ? $_POST['difficulty'] : 'Medium';
        $frequently   = isset($_POST['is_frequently_asked']) ? 1 : 0;
        $status       = in_array($_POST['status'] ?? '', $statuses, true) ? $_POST['status'] : 'Published';

        if ($courseId <= 0 || $semesterId <= 0 || $subjectId <= 0 || $question === '' || $answer === '') {
            setFlash('danger', 'Course, Semester, Subject, Question, and Answer are required.');
            redirect('important_qa.php');
        }

        if ($action === 'add') {
            $stmt = $pdo->prepare('
                INSERT INTO important_qa
                (course_id, semester_id, subject_id, unit_name, question, answer, marks_weightage, difficulty, is_frequently_asked, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ');
            $stmt->execute([$courseId, $semesterId, $subjectId, $unitName, $question, $answer, $marks, $difficulty, $frequently, $status]);
            setFlash('success', 'Important Question & Answer added successfully.');
        } else {
            $stmt = $pdo->prepare('
                UPDATE important_qa
                SET course_id = ?, semester_id = ?, subject_id = ?, unit_name = ?, question = ?, answer = ?,
                    marks_weightage = ?, difficulty = ?, is_frequently_asked = ?, status = ?
                WHERE id = ?
            ');
            $stmt->execute([$courseId, $semesterId, $subjectId, $unitName, $question, $answer, $marks, $difficulty, $frequently, $status, $id]);
            setFlash('success', 'Important Question & Answer updated successfully.');
        }
        redirect('important_qa.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            $pdo->prepare('DELETE FROM important_qa WHERE id = ?')->execute([$id]);
            setFlash('success', 'Important Q&A deleted successfully.');
        }
        redirect('important_qa.php');
    }
}

// Filters
$search = trim((string)($_GET['search'] ?? ''));
$courseFilter = (int)($_GET['course_id'] ?? 0);
$semesterFilter = (int)($_GET['semester_id'] ?? 0);
$diffFilter = trim((string)($_GET['difficulty'] ?? ''));
$page = max(1, (int)($_GET['page'] ?? 1));

$filterSemesters = [];
if ($courseFilter > 0) {
    $sStmt = $pdo->prepare('SELECT id, semester_name FROM semesters WHERE course_id = ? ORDER BY semester_number ASC');
    $sStmt->execute([$courseFilter]);
    $filterSemesters = $sStmt->fetchAll();
}

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(qa.question LIKE ? OR qa.answer LIKE ? OR qa.unit_name LIKE ? OR sub.subject_name LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like, $like);
}
if ($courseFilter > 0) {
    $where[] = 'qa.course_id = ?';
    $params[] = $courseFilter;
}
if ($semesterFilter > 0) {
    $where[] = 'qa.semester_id = ?';
    $params[] = $semesterFilter;
}
if (in_array($diffFilter, $difficulties, true)) {
    $where[] = 'qa.difficulty = ?';
    $params[] = $diffFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM important_qa qa JOIN subjects sub ON sub.id = qa.subject_id {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT qa.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name
    FROM important_qa qa
    JOIN courses c ON c.id = qa.course_id
    JOIN semesters s ON s.id = qa.semester_id
    JOIN subjects sub ON sub.id = qa.subject_id
    {$whereSql}
    ORDER BY qa.id DESC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$items = $stmt->fetchAll();

$pageTitle = 'Important Questions & Answers';
$pageSubtitle = 'Curate exam-focused descriptive questions, model answers, and marks weightage';
$activePage = 'important_qa';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="important_qa.php" class="row g-2 align-items-end">
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Search</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Keyword in question, answer, unit...">
            </div>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Course</label>
            <select name="course_id" id="filterQaCourse" class="form-select form-select-sm"
                    data-course-select data-semester-target="#filterQaSemester" data-semester-placeholder="All Semesters">
                <option value="">All Courses</option>
                <?php foreach ($allCourses as $c): ?>
                    <option value="<?= (int)$c['id'] ?>" <?= $courseFilter === (int)$c['id'] ? 'selected' : '' ?>><?= e($c['course_code']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Semester</label>
            <select name="semester_id" id="filterQaSemester" class="form-select form-select-sm">
                <option value="">All Semesters</option>
                <?php foreach ($filterSemesters as $fs): ?>
                    <option value="<?= (int)$fs['id'] ?>" <?= $semesterFilter === (int)$fs['id'] ? 'selected' : '' ?>><?= e($fs['semester_name']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Difficulty</label>
            <select name="difficulty" class="form-select form-select-sm">
                <option value="">All Levels</option>
                <?php foreach ($difficulties as $df): ?>
                    <option value="<?= e($df) ?>" <?= $diffFilter === $df ? 'selected' : '' ?>><?= e($df) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="important_qa.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#qaFormModal" onclick="openQaModal()">
                <i class="bi bi-plus-lg me-1"></i>Add Q&amp;A
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Important Q&amp;A Bank <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> entries)</span></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Question &amp; Unit</th>
                    <th>Course / Subject</th>
                    <th>Marks</th>
                    <th>Difficulty</th>
                    <th>Status</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$items): ?>
                    <tr><td colspan="6" class="text-center text-muted py-5">No Important Q&amp;A entries found.</td></tr>
                <?php else: ?>
                    <?php foreach ($items as $qa): ?>
                        <tr>
                            <td style="max-width: 380px;">
                                <div class="fw-semibold text-dark"><?= e($qa['question']) ?></div>
                                <div class="small text-muted mt-1">
                                    <?= e($qa['unit_name'] ?: 'General') ?>
                                    <?php if ((int)$qa['is_frequently_asked'] === 1): ?>
                                        <span class="dm-badge badge-dm-teal ms-1"><i class="bi bi-fire"></i> Frequently Asked</span>
                                    <?php endif; ?>
                                </div>
                            </td>
                            <td class="small">
                                <span class="dm-code-pill"><?= e($qa['course_code']) ?></span>
                                <span class="text-muted ms-1"><?= e($qa['semester_name']) ?></span>
                                <div class="mt-1"><?= e($qa['subject_code'] . ' - ' . $qa['subject_name']) ?></div>
                            </td>
                            <td class="fw-semibold small"><?= (int)$qa['marks_weightage'] ?> Marks</td>
                            <td><span class="dm-badge <?= badgeClass($qa['difficulty']) ?>"><?= e($qa['difficulty']) ?></span></td>
                            <td><span class="dm-badge <?= badgeClass($qa['status']) ?>"><?= e($qa['status']) ?></span></td>
                            <td class="text-end text-nowrap">
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View Full Q&A"
                                        onclick='viewQa(<?= json_encode($qa, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editQa(<?= json_encode($qa, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$qa['id'] ?>"
                                        data-label="<?= e(mb_substr($qa['question'], 0, 50)) ?>"
                                        data-url="important_qa.php">
                                    <i class="bi bi-trash text-danger"></i>
                                </button>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
    <div class="px-4 py-3 border-top d-flex justify-content-between align-items-center flex-wrap gap-2">
        <div class="small text-muted">Showing <?= count($items) ?> of <?= $pagination['total_rows'] ?> entries</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Q&A Modal -->
<div class="modal fade" id="qaFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="qaModalTitle">Add Important Q&amp;A</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="important_qa.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="qaAction" value="add">
                <input type="hidden" name="id" id="qaId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Course *</label>
                            <select class="form-select" name="course_id" id="qaCourseId"
                                    data-course-select data-semester-target="#qaSemesterId" data-subject-target="#qaSubjectId" required>
                                <option value="">-- Select Course --</option>
                                <?php foreach ($allCourses as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= e($c['course_code'] . ' - ' . $c['course_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Semester *</label>
                            <select class="form-select" name="semester_id" id="qaSemesterId"
                                    data-semester-select data-course-source="#qaCourseId" data-subject-target="#qaSubjectId" required>
                                <option value="">-- Select Semester --</option>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Subject *</label>
                            <select class="form-select" name="subject_id" id="qaSubjectId" required>
                                <option value="">-- Select Subject --</option>
                            </select>
                        </div>
                        <div class="col-md-5">
                            <label class="form-label fw-semibold small">Unit / Chapter Name</label>
                            <input type="text" class="form-control" name="unit_name" id="qaUnit" placeholder="e.g. Unit 2: Normalization" maxlength="100">
                        </div>
                        <div class="col-md-2">
                            <label class="form-label fw-semibold small">Marks</label>
                            <input type="number" class="form-control" name="marks_weightage" id="qaMarks" min="1" max="100" value="5">
                        </div>
                        <div class="col-md-3">
                            <label class="form-label fw-semibold small">Difficulty</label>
                            <select class="form-select" name="difficulty" id="qaDifficulty">
                                <?php foreach ($difficulties as $df): ?>
                                    <option value="<?= e($df) ?>"><?= e($df) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-2">
                            <label class="form-label fw-semibold small">Status</label>
                            <select class="form-select" name="status" id="qaStatus">
                                <?php foreach ($statuses as $st): ?>
                                    <option value="<?= e($st) ?>"><?= e($st) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Question *</label>
                            <textarea class="form-control" name="question" id="qaQuestion" rows="2" required></textarea>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Model Answer *</label>
                            <textarea class="form-control" name="answer" id="qaAnswer" rows="5" required></textarea>
                        </div>
                        <div class="col-12">
                            <div class="form-check">
                                <input class="form-check-input" type="checkbox" name="is_frequently_asked" id="qaFreq" checked>
                                <label class="form-check-label small fw-semibold" for="qaFreq">Mark as Frequently Asked Exam Question</label>
                            </div>
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="qaSubmitBtn">Save Q&amp;A</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Q&A Modal -->
<div class="modal fade" id="qaViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-patch-question text-success me-2"></i>Important Q&amp;A View</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="qaViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$extraScripts = <<<'HTML'
<script>
function openQaModal() {
    document.getElementById('qaModalTitle').textContent = 'Add Important Q&A';
    document.getElementById('qaAction').value = 'add';
    document.getElementById('qaId').value = '';
    document.getElementById('qaCourseId').value = '';
    document.getElementById('qaSemesterId').innerHTML = '<option value="">-- Select Semester --</option>';
    document.getElementById('qaSubjectId').innerHTML = '<option value="">-- Select Subject --</option>';
    document.getElementById('qaUnit').value = '';
    document.getElementById('qaMarks').value = '5';
    document.getElementById('qaDifficulty').value = 'Medium';
    document.getElementById('qaStatus').value = 'Published';
    document.getElementById('qaQuestion').value = '';
    document.getElementById('qaAnswer').value = '';
    document.getElementById('qaFreq').checked = true;
    document.getElementById('qaSubmitBtn').textContent = 'Save Q&A';
}

async function editQa(qa) {
    document.getElementById('qaModalTitle').textContent = 'Edit Important Q&A';
    document.getElementById('qaAction').value = 'edit';
    document.getElementById('qaId').value = qa.id;
    document.getElementById('qaCourseId').value = qa.course_id;
    await window.loadSemestersForCourse(qa.course_id, document.getElementById('qaSemesterId'), qa.semester_id);
    await window.loadSubjectsForSemester(qa.course_id, qa.semester_id, document.getElementById('qaSubjectId'), qa.subject_id);
    document.getElementById('qaUnit').value = qa.unit_name || '';
    document.getElementById('qaMarks').value = qa.marks_weightage;
    document.getElementById('qaDifficulty').value = qa.difficulty;
    document.getElementById('qaStatus').value = qa.status;
    document.getElementById('qaQuestion').value = qa.question;
    document.getElementById('qaAnswer').value = qa.answer;
    document.getElementById('qaFreq').checked = Number(qa.is_frequently_asked) === 1;
    document.getElementById('qaSubmitBtn').textContent = 'Update Q&A';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('qaFormModal')).show();
}

function viewQa(qa) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    document.getElementById('qaViewBody').innerHTML = `
        <div class="d-flex flex-wrap gap-2 mb-3">
            <span class="dm-code-pill">${esc(qa.course_code)}</span>
            <span class="dm-badge badge-dm-info">${esc(qa.semester_name)} &bull; ${esc(qa.subject_code)}</span>
            <span class="dm-badge badge-dm-teal">${esc(qa.marks_weightage)} Marks</span>
            <span class="dm-badge badge-dm-secondary">${esc(qa.difficulty)}</span>
        </div>
        <div class="small text-muted mb-1">${esc(qa.unit_name || 'General Unit')}</div>
        <h6 class="fw-bold text-dark mb-3">Q: ${esc(qa.question)}</h6>
        <div class="p-3 rounded-3 bg-light border">
            <div class="fw-semibold text-success small mb-1">Model Answer:</div>
            <div class="text-dark" style="white-space: pre-line;">${esc(qa.answer)}</div>
        </div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('qaViewModal')).show();
}
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

