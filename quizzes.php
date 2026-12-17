<?php
/**
 * DegreeMate - Quiz Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allCourses = $pdo->query('SELECT id, course_code, course_name FROM courses ORDER BY course_code ASC')->fetchAll();
$difficulties = ['Easy', 'Medium', 'Hard'];
$statuses = ['Published', 'Draft', 'Archived'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('quizzes.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id              = (int)($_POST['id'] ?? 0);
        $courseId        = (int)($_POST['course_id'] ?? 0);
        $semesterId      = (int)($_POST['semester_id'] ?? 0);
        $subjectId       = (int)($_POST['subject_id'] ?? 0);
        $title           = trim((string)($_POST['title'] ?? ''));
        $description     = trim((string)($_POST['description'] ?? ''));
        $durationMinutes = max(1, min(300, (int)($_POST['duration_minutes'] ?? 20)));
        $totalMarks      = max(1, min(500, (int)($_POST['total_marks'] ?? 10)));
        $passingMarks    = max(0, min($totalMarks, (int)($_POST['passing_marks'] ?? 4)));
        $difficulty      = in_array($_POST['difficulty'] ?? '', $difficulties, true) ? $_POST['difficulty'] : 'Medium';
        $status          = in_array($_POST['status'] ?? '', $statuses, true) ? $_POST['status'] : 'Published';

        if ($courseId <= 0 || $semesterId <= 0 || $subjectId <= 0 || $title === '') {
            setFlash('danger', 'Course, Semester, Subject, and Quiz Title are required.');
            redirect('quizzes.php');
        }

        if ($action === 'add') {
            $stmt = $pdo->prepare('
                INSERT INTO quizzes
                (course_id, semester_id, subject_id, title, description, duration_minutes, total_marks, passing_marks, difficulty, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ');
            $stmt->execute([$courseId, $semesterId, $subjectId, $title, $description, $durationMinutes, $totalMarks, $passingMarks, $difficulty, $status]);
            $newQuizId = (int)$pdo->lastInsertId();
            setFlash('success', "Quiz '{$title}' created. Now add MCQs and answer keys.");
            redirect("quiz_questions.php?quiz_id={$newQuizId}");
        } else {
            $stmt = $pdo->prepare('
                UPDATE quizzes
                SET course_id = ?, semester_id = ?, subject_id = ?, title = ?, description = ?,
                    duration_minutes = ?, total_marks = ?, passing_marks = ?, difficulty = ?, status = ?
                WHERE id = ?
            ');
            $stmt->execute([$courseId, $semesterId, $subjectId, $title, $description, $durationMinutes, $totalMarks, $passingMarks, $difficulty, $status, $id]);
            setFlash('success', "Quiz '{$title}' updated successfully.");
            redirect('quizzes.php');
        }
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            $pdo->prepare('DELETE FROM quizzes WHERE id = ?')->execute([$id]);
            setFlash('success', 'Quiz and its MCQs deleted successfully.');
        }
        redirect('quizzes.php');
    }
}

// Filters
$search = trim((string)($_GET['search'] ?? ''));
$courseFilter = (int)($_GET['course_id'] ?? 0);
$semesterFilter = (int)($_GET['semester_id'] ?? 0);
$diffFilter = trim((string)($_GET['difficulty'] ?? ''));
$statusFilter = trim((string)($_GET['status'] ?? ''));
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
    $where[] = '(q.title LIKE ? OR q.description LIKE ? OR sub.subject_name LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like);
}
if ($courseFilter > 0) {
    $where[] = 'q.course_id = ?';
    $params[] = $courseFilter;
}
if ($semesterFilter > 0) {
    $where[] = 'q.semester_id = ?';
    $params[] = $semesterFilter;
}
if (in_array($diffFilter, $difficulties, true)) {
    $where[] = 'q.difficulty = ?';
    $params[] = $diffFilter;
}
if (in_array($statusFilter, $statuses, true)) {
    $where[] = 'q.status = ?';
    $params[] = $statusFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM quizzes q JOIN subjects sub ON sub.id = q.subject_id {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT q.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name,
           (SELECT COUNT(*) FROM quiz_questions qq WHERE qq.quiz_id = q.id) AS mcq_count,
           (SELECT COUNT(*) FROM quiz_results qr WHERE qr.quiz_id = q.id) AS attempt_count
    FROM quizzes q
    JOIN courses c ON c.id = q.course_id
    JOIN semesters s ON s.id = q.semester_id
    JOIN subjects sub ON sub.id = q.subject_id
    {$whereSql}
    ORDER BY q.id DESC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$quizzes = $stmt->fetchAll();

// Preload questions grouped by quiz_id for quick Answer Key View Modal
$quizQuestionsMap = [];
if ($quizzes) {
    $ids = array_map(static fn($r) => (int)$r['id'], $quizzes);
    $placeholders = implode(',', array_fill(0, count($ids), '?'));
    $qqStmt = $pdo->prepare("SELECT * FROM quiz_questions WHERE quiz_id IN ({$placeholders}) ORDER BY question_order ASC, id ASC");
    $qqStmt->execute($ids);
    foreach ($qqStmt->fetchAll() as $qq) {
        $quizQuestionsMap[(int)$qq['quiz_id']][] = $qq;
    }
}

$pageTitle = 'Quiz Management';
$pageSubtitle = 'Create subject-wise MCQ quizzes, configure marks, and inspect answer keys';
$activePage = 'quizzes';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="quizzes.php" class="row g-2 align-items-end">
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Search</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Quiz title or subject...">
            </div>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Course</label>
            <select name="course_id" id="filterQuizCourse" class="form-select form-select-sm"
                    data-course-select data-semester-target="#filterQuizSemester" data-semester-placeholder="All Semesters">
                <option value="">All Courses</option>
                <?php foreach ($allCourses as $c): ?>
                    <option value="<?= (int)$c['id'] ?>" <?= $courseFilter === (int)$c['id'] ? 'selected' : '' ?>><?= e($c['course_code']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Semester</label>
            <select name="semester_id" id="filterQuizSemester" class="form-select form-select-sm">
                <option value="">All Semesters</option>
                <?php foreach ($filterSemesters as $fs): ?>
                    <option value="<?= (int)$fs['id'] ?>" <?= $semesterFilter === (int)$fs['id'] ? 'selected' : '' ?>><?= e($fs['semester_name']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Difficulty</label>
            <select name="difficulty" class="form-select form-select-sm">
                <option value="">All</option>
                <?php foreach ($difficulties as $df): ?>
                    <option value="<?= e($df) ?>" <?= $diffFilter === $df ? 'selected' : '' ?>><?= e($df) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="quizzes.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#quizFormModal" onclick="openQuizModal()">
                <i class="bi bi-plus-lg me-1"></i>New Quiz
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Quizzes <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> total)</span></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Quiz Title</th>
                    <th>Course / Subject</th>
                    <th>Config</th>
                    <th>MCQs &amp; Attempts</th>
                    <th>Difficulty</th>
                    <th>Status</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$quizzes): ?>
                    <tr><td colspan="7" class="text-center text-muted py-5">No quizzes found.</td></tr>
                <?php else: ?>
                    <?php foreach ($quizzes as $q): ?>
                        <?php $qMcqs = $quizQuestionsMap[(int)$q['id']] ?? []; ?>
                        <tr>
                            <td>
                                <div class="fw-semibold text-dark"><?= e($q['title']) ?></div>
                                <div class="small text-muted text-truncate" style="max-width: 260px;"><?= e($q['description']) ?></div>
                            </td>
                            <td class="small">
                                <span class="dm-code-pill"><?= e($q['course_code']) ?></span>
                                <span class="text-muted ms-1"><?= e($q['semester_name']) ?></span>
                                <div class="mt-1"><?= e($q['subject_code'] . ' - ' . $q['subject_name']) ?></div>
                            </td>
                            <td class="small">
                                <div><i class="bi bi-clock me-1 text-primary"></i><?= (int)$q['duration_minutes'] ?> mins</div>
                                <div class="text-muted">Marks: <?= (int)$q['total_marks'] ?> (Pass: <?= (int)$q['passing_marks'] ?>)</div>
                            </td>
                            <td class="small">
                                <a href="quiz_questions.php?quiz_id=<?= (int)$q['id'] ?>" class="dm-badge badge-dm-teal text-decoration-none me-1">
                                    <?= (int)$q['mcq_count'] ?> MCQs
                                </a>
                                <span class="dm-badge badge-dm-secondary"><?= (int)$q['attempt_count'] ?> Attempts</span>
                            </td>
                            <td><span class="dm-badge <?= badgeClass($q['difficulty']) ?>"><?= e($q['difficulty']) ?></span></td>
                            <td><span class="dm-badge <?= badgeClass($q['status']) ?>"><?= e($q['status']) ?></span></td>
                            <td class="text-end text-nowrap">
                                <a href="quiz_questions.php?quiz_id=<?= (int)$q['id'] ?>" class="btn btn-sm btn-dm-primary" title="Manage MCQs & Answer Key">
                                    <i class="bi bi-list-check me-1"></i>MCQs
                                </a>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View Quiz & Answer Key"
                                        onclick='viewQuiz(<?= json_encode($q, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>, <?= json_encode($qMcqs, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editQuiz(<?= json_encode($q, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$q['id'] ?>"
                                        data-label="<?= e($q['title']) ?>"
                                        data-url="quizzes.php">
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
        <div class="small text-muted">Showing <?= count($quizzes) ?> of <?= $pagination['total_rows'] ?> quizzes</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Quiz Modal -->
<div class="modal fade" id="quizFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="quizModalTitle">Create Quiz</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="quizzes.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="quizAction" value="add">
                <input type="hidden" name="id" id="quizId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Course *</label>
                            <select class="form-select" name="course_id" id="quizCourseId"
                                    data-course-select data-semester-target="#quizSemesterId" data-subject-target="#quizSubjectId" required>
                                <option value="">-- Select Course --</option>
                                <?php foreach ($allCourses as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= e($c['course_code'] . ' - ' . $c['course_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Semester *</label>
                            <select class="form-select" name="semester_id" id="quizSemesterId"
                                    data-semester-select data-course-source="#quizCourseId" data-subject-target="#quizSubjectId" required>
                                <option value="">-- Select Semester --</option>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Subject *</label>
                            <select class="form-select" name="subject_id" id="quizSubjectId" required>
                                <option value="">-- Select Subject --</option>
                            </select>
                        </div>
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small">Quiz Title *</label>
                            <input type="text" class="form-control" name="title" id="quizTitle" placeholder="e.g. DBMS & SQL Core Concepts Quiz" maxlength="200" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Duration (Minutes)</label>
                            <input type="number" class="form-control" name="duration_minutes" id="quizDuration" min="1" max="300" value="20">
                        </div>
                        <div class="col-md-3">
                            <label class="form-label fw-semibold small">Total Marks</label>
                            <input type="number" class="form-control" name="total_marks" id="quizTotalMarks" min="1" max="500" value="10">
                        </div>
                        <div class="col-md-3">
                            <label class="form-label fw-semibold small">Passing Marks</label>
                            <input type="number" class="form-control" name="passing_marks" id="quizPassingMarks" min="0" max="500" value="4">
                        </div>
                        <div class="col-md-3">
                            <label class="form-label fw-semibold small">Difficulty</label>
                            <select class="form-select" name="difficulty" id="quizDifficulty">
                                <?php foreach ($difficulties as $df): ?>
                                    <option value="<?= e($df) ?>"><?= e($df) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-3">
                            <label class="form-label fw-semibold small">Status</label>
                            <select class="form-select" name="status" id="quizStatus">
                                <?php foreach ($statuses as $st): ?>
                                    <option value="<?= e($st) ?>"><?= e($st) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Description / Instructions</label>
                            <textarea class="form-control" name="description" id="quizDesc" rows="3"></textarea>
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="quizSubmitBtn">Create Quiz</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Quiz & Answer Key Modal -->
<div class="modal fade" id="quizViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-scrollable modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-ui-checks-grid text-success me-2"></i>Quiz Overview &amp; Answer Key</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="quizViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <a href="#" id="quizManageMcqsLink" class="btn btn-dm-primary btn-sm"><i class="bi bi-list-check me-1"></i>Manage MCQs</a>
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$autoOpenAdd = (isset($_GET['open']) && $_GET['open'] === 'add') ? 'true' : 'false';
$extraScripts = <<<HTML
<script>
function openQuizModal() {
    document.getElementById('quizModalTitle').textContent = 'Create Quiz';
    document.getElementById('quizAction').value = 'add';
    document.getElementById('quizId').value = '';
    document.getElementById('quizCourseId').value = '';
    document.getElementById('quizSemesterId').innerHTML = '<option value="">-- Select Semester --</option>';
    document.getElementById('quizSubjectId').innerHTML = '<option value="">-- Select Subject --</option>';
    document.getElementById('quizTitle').value = '';
    document.getElementById('quizDuration').value = '20';
    document.getElementById('quizTotalMarks').value = '10';
    document.getElementById('quizPassingMarks').value = '4';
    document.getElementById('quizDifficulty').value = 'Medium';
    document.getElementById('quizStatus').value = 'Published';
    document.getElementById('quizDesc').value = '';
    document.getElementById('quizSubmitBtn').textContent = 'Create & Add MCQs';
}

async function editQuiz(q) {
    document.getElementById('quizModalTitle').textContent = 'Edit Quiz';
    document.getElementById('quizAction').value = 'edit';
    document.getElementById('quizId').value = q.id;
    document.getElementById('quizCourseId').value = q.course_id;
    await window.loadSemestersForCourse(q.course_id, document.getElementById('quizSemesterId'), q.semester_id);
    await window.loadSubjectsForSemester(q.course_id, q.semester_id, document.getElementById('quizSubjectId'), q.subject_id);
    document.getElementById('quizTitle').value = q.title;
    document.getElementById('quizDuration').value = q.duration_minutes;
    document.getElementById('quizTotalMarks').value = q.total_marks;
    document.getElementById('quizPassingMarks').value = q.passing_marks;
    document.getElementById('quizDifficulty').value = q.difficulty;
    document.getElementById('quizStatus').value = q.status;
    document.getElementById('quizDesc').value = q.description || '';
    document.getElementById('quizSubmitBtn').textContent = 'Update Quiz';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('quizFormModal')).show();
}

function viewQuiz(q, mcqs) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    let mcqsHtml = '';
    if (!mcqs || mcqs.length === 0) {
        mcqsHtml = '<div class="alert alert-light border small text-muted mb-0">No MCQs added to this quiz yet.</div>';
    } else {
        mcqsHtml = mcqs.map((m, idx) => {
            const opts = [
                { key: 'A', val: m.option_a },
                { key: 'B', val: m.option_b },
                { key: 'C', val: m.option_c },
                { key: 'D', val: m.option_d },
            ].map(o => `<div class="dm-option-item \${m.correct_option === o.key ? 'is-correct' : ''} small">
                <strong>\${o.key}.</strong> \${esc(o.val)}
                \${m.correct_option === o.key ? '<span class="badge bg-success float-end">Answer Key</span>' : ''}
            </div>`).join('');
            return `<div class="p-3 border rounded-3 mb-3 bg-light">
                <div class="fw-semibold mb-2">Q\${idx + 1}. \${esc(m.question_text)} <span class="badge bg-secondary ms-1">\${esc(m.marks)}M</span></div>
                \${opts}
                \${m.explanation ? `<div class="small text-muted mt-2"><strong>Explanation:</strong> \${esc(m.explanation)}</div>` : ''}
            </div>`;
        }).join('');
    }

    document.getElementById('quizViewBody').innerHTML = `
        <div class="mb-2">
            <span class="dm-code-pill">\${esc(q.course_code)}</span>
            <span class="dm-badge badge-dm-info ms-1">\${esc(q.semester_name)} &bull; \${esc(q.subject_code)}</span>
        </div>
        <h5 class="fw-bold mb-1">\${esc(q.title)}</h5>
        <p class="small text-muted mb-3">\${esc(q.description || '')}</p>
        <div class="d-flex flex-wrap gap-2 mb-3">
            <span class="dm-badge badge-dm-teal">\${esc(q.duration_minutes)} Mins</span>
            <span class="dm-badge badge-dm-info">Total Marks: \${esc(q.total_marks)}</span>
            <span class="dm-badge badge-dm-secondary">Passing: \${esc(q.passing_marks)}</span>
        </div>
        <h6 class="fw-bold border-bottom pb-2 mb-3">MCQs &amp; Answer Key (\${mcqs ? mcqs.length : 0})</h6>
        \${mcqsHtml}
    `;
    document.getElementById('quizManageMcqsLink').href = 'quiz_questions.php?quiz_id=' + encodeURIComponent(q.id);
    bootstrap.Modal.getOrCreateInstance(document.getElementById('quizViewModal')).show();
}

document.addEventListener('DOMContentLoaded', () => {
    if ({$autoOpenAdd}) {
        openQuizModal();
        bootstrap.Modal.getOrCreateInstance(document.getElementById('quizFormModal')).show();
    }
});
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

