<?php
/**
 * DegreeMate - Previous Year Question Papers Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allCourses = $pdo->query('SELECT id, course_code, course_name FROM courses ORDER BY course_code ASC')->fetchAll();
$sessions = ['May/June', 'Nov/Dec', 'April/May', 'Supplementary', 'Model Paper'];
$statuses = ['Published', 'Draft'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('question_papers.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id             = (int)($_POST['id'] ?? 0);
        $courseId       = (int)($_POST['course_id'] ?? 0);
        $semesterId     = (int)($_POST['semester_id'] ?? 0);
        $subjectId      = (int)($_POST['subject_id'] ?? 0);
        $title          = trim((string)($_POST['title'] ?? ''));
        $examYear       = max(2000, min(2099, (int)($_POST['exam_year'] ?? date('Y'))));
        $examSession    = in_array($_POST['exam_session'] ?? '', $sessions, true) ? $_POST['exam_session'] : 'May/June';
        $universityName = trim((string)($_POST['university_name'] ?? ''));
        $status         = in_array($_POST['status'] ?? '', $statuses, true) ? $_POST['status'] : 'Published';

        if ($courseId <= 0 || $semesterId <= 0 || $subjectId <= 0 || $title === '') {
            setFlash('danger', 'Course, Semester, Subject, and Title are required.');
            redirect('question_papers.php');
        }

        $relStmt = $pdo->prepare('
            SELECT c.course_code
            FROM subjects sub
            JOIN courses c ON c.id = sub.course_id
            WHERE sub.id = ? AND sub.semester_id = ? AND sub.course_id = ?
        ');
        $relStmt->execute([$subjectId, $semesterId, $courseId]);
        $relRow = $relStmt->fetch();
        if (!$relRow) {
            setFlash('danger', 'Invalid Course / Semester / Subject combination.');
            redirect('question_papers.php');
        }
        $courseCode = $relRow['course_code'];

        if ($action === 'add') {
            $upload = handlePdfUpload($_FILES['pdf_file'] ?? [], 'question_papers', $courseCode);
            if (!$upload['success']) {
                setFlash('danger', $upload['error']);
                redirect('question_papers.php');
            }

            $stmt = $pdo->prepare('
                INSERT INTO question_papers
                (course_id, semester_id, subject_id, title, exam_year, exam_session, university_name, file_name, file_path, file_size, uploaded_by, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ');
            $stmt->execute([
                $courseId,
                $semesterId,
                $subjectId,
                $title,
                $examYear,
                $examSession,
                $universityName,
                $upload['file_name'],
                $upload['file_path'],
                $upload['file_size'],
                $_SESSION['admin_id'],
                $status,
            ]);
            setFlash('success', "Question paper '{$title}' uploaded successfully.");
            redirect('question_papers.php');
        }

        $existingStmt = $pdo->prepare('SELECT * FROM question_papers WHERE id = ?');
        $existingStmt->execute([$id]);
        $existing = $existingStmt->fetch();
        if (!$existing) {
            setFlash('danger', 'Question paper record not found.');
            redirect('question_papers.php');
        }

        $fileName = $existing['file_name'];
        $filePath = $existing['file_path'];
        $fileSize = (int)$existing['file_size'];

        if (isset($_FILES['pdf_file']) && ($_FILES['pdf_file']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
            $upload = handlePdfUpload($_FILES['pdf_file'], 'question_papers', $courseCode);
            if (!$upload['success']) {
                setFlash('danger', $upload['error']);
                redirect('question_papers.php');
            }
            deleteUploadedFile($existing['file_path']);
            $fileName = $upload['file_name'];
            $filePath = $upload['file_path'];
            $fileSize = $upload['file_size'];
        }

        $stmt = $pdo->prepare('
            UPDATE question_papers
            SET course_id = ?, semester_id = ?, subject_id = ?, title = ?, exam_year = ?, exam_session = ?, university_name = ?,
                file_name = ?, file_path = ?, file_size = ?, status = ?
            WHERE id = ?
        ');
        $stmt->execute([
            $courseId,
            $semesterId,
            $subjectId,
            $title,
            $examYear,
            $examSession,
            $universityName,
            $fileName,
            $filePath,
            $fileSize,
            $status,
            $id,
        ]);
        setFlash('success', "Question paper '{$title}' updated successfully.");
        redirect('question_papers.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        $stmt = $pdo->prepare('SELECT file_path FROM question_papers WHERE id = ?');
        $stmt->execute([$id]);
        $row = $stmt->fetch();
        if ($row) {
            deleteUploadedFile($row['file_path']);
            $pdo->prepare('DELETE FROM question_papers WHERE id = ?')->execute([$id]);
            setFlash('success', 'Question paper and PDF deleted successfully.');
        }
        redirect('question_papers.php');
    }
}

// Filters
$search = trim((string)($_GET['search'] ?? ''));
$courseFilter = (int)($_GET['course_id'] ?? 0);
$semesterFilter = (int)($_GET['semester_id'] ?? 0);
$yearFilter = (int)($_GET['exam_year'] ?? 0);
$sessionFilter = trim((string)($_GET['exam_session'] ?? ''));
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
    $where[] = '(qp.title LIKE ? OR qp.university_name LIKE ? OR sub.subject_name LIKE ? OR sub.subject_code LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like, $like);
}
if ($courseFilter > 0) {
    $where[] = 'qp.course_id = ?';
    $params[] = $courseFilter;
}
if ($semesterFilter > 0) {
    $where[] = 'qp.semester_id = ?';
    $params[] = $semesterFilter;
}
if ($yearFilter > 0) {
    $where[] = 'qp.exam_year = ?';
    $params[] = $yearFilter;
}
if (in_array($sessionFilter, $sessions, true)) {
    $where[] = 'qp.exam_session = ?';
    $params[] = $sessionFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM question_papers qp JOIN subjects sub ON sub.id = qp.subject_id {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT qp.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name
    FROM question_papers qp
    JOIN courses c ON c.id = qp.course_id
    JOIN semesters s ON s.id = qp.semester_id
    JOIN subjects sub ON sub.id = qp.subject_id
    {$whereSql}
    ORDER BY qp.exam_year DESC, qp.id DESC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$papers = $stmt->fetchAll();

$yearsList = $pdo->query('SELECT DISTINCT exam_year FROM question_papers ORDER BY exam_year DESC')->fetchAll(PDO::FETCH_COLUMN);

$pageTitle = 'Previous Year Question Papers';
$pageSubtitle = 'Upload and organize university exam question papers by course, semester, and year';
$activePage = 'question_papers';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="question_papers.php" class="row g-2 align-items-end">
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Search</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Title, university, subject...">
            </div>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Course</label>
            <select name="course_id" id="filterQpCourse" class="form-select form-select-sm"
                    data-course-select data-semester-target="#filterQpSemester" data-semester-placeholder="All Semesters">
                <option value="">All Courses</option>
                <?php foreach ($allCourses as $c): ?>
                    <option value="<?= (int)$c['id'] ?>" <?= $courseFilter === (int)$c['id'] ? 'selected' : '' ?>><?= e($c['course_code']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Semester</label>
            <select name="semester_id" id="filterQpSemester" class="form-select form-select-sm">
                <option value="">All Semesters</option>
                <?php foreach ($filterSemesters as $fs): ?>
                    <option value="<?= (int)$fs['id'] ?>" <?= $semesterFilter === (int)$fs['id'] ? 'selected' : '' ?>><?= e($fs['semester_name']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Exam Year</label>
            <select name="exam_year" class="form-select form-select-sm">
                <option value="">All Years</option>
                <?php foreach ($yearsList as $yr): ?>
                    <option value="<?= (int)$yr ?>" <?= $yearFilter === (int)$yr ? 'selected' : '' ?>><?= (int)$yr ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="question_papers.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#qpFormModal" onclick="openQpModal()">
                <i class="bi bi-plus-lg me-1"></i>Upload Paper
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Question Papers <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> papers)</span></span>
        <span class="small text-muted"><i class="bi bi-folder2-open me-1"></i>Stored in <code>uploads/question_papers/&lt;course&gt;/</code></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Paper Title</th>
                    <th>Course / Subject</th>
                    <th>Year &amp; Session</th>
                    <th>University</th>
                    <th>Status</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$papers): ?>
                    <tr><td colspan="6" class="text-center text-muted py-5">No question papers found.</td></tr>
                <?php else: ?>
                    <?php foreach ($papers as $qp): ?>
                        <tr>
                            <td>
                                <div class="d-flex align-items-center gap-2">
                                    <i class="bi bi-file-earmark-text-fill text-primary fs-4"></i>
                                    <div>
                                        <div class="fw-semibold text-dark"><?= e($qp['title']) ?></div>
                                        <div class="small text-muted"><?= e(formatBytes((int)$qp['file_size'])) ?> &bull; <span class="font-monospace"><?= e($qp['file_name']) ?></span></div>
                                    </div>
                                </div>
                            </td>
                            <td class="small">
                                <span class="dm-code-pill"><?= e($qp['course_code']) ?></span>
                                <span class="text-muted ms-1"><?= e($qp['semester_name']) ?></span>
                                <div class="mt-1"><?= e($qp['subject_code'] . ' - ' . $qp['subject_name']) ?></div>
                            </td>
                            <td class="small">
                                <span class="fw-bold text-dark"><?= e($qp['exam_year']) ?></span>
                                <div class="text-muted"><?= e($qp['exam_session']) ?></div>
                            </td>
                            <td class="small text-muted"><?= e($qp['university_name'] ?: '—') ?></td>
                            <td><span class="dm-badge <?= badgeClass($qp['status']) ?>"><?= e($qp['status']) ?></span></td>
                            <td class="text-end text-nowrap">
                                <a href="view_pdf.php?type=question_paper&id=<?= (int)$qp['id'] ?>" target="_blank" class="btn btn-sm btn-dm-outline" title="Open PDF">
                                    <i class="bi bi-file-pdf text-danger"></i>
                                </a>
                                <a href="view_pdf.php?type=question_paper&id=<?= (int)$qp['id'] ?>&download=1" class="btn btn-sm btn-dm-outline" title="Download">
                                    <i class="bi bi-download text-success"></i>
                                </a>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View"
                                        onclick='viewQp(<?= json_encode($qp, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editQp(<?= json_encode($qp, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$qp['id'] ?>"
                                        data-label="<?= e($qp['title']) ?>"
                                        data-url="question_papers.php">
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
        <div class="small text-muted">Showing <?= count($papers) ?> of <?= $pagination['total_rows'] ?> papers</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Question Paper Modal -->
<div class="modal fade" id="qpFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="qpModalTitle">Upload Question Paper</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="question_papers.php" enctype="multipart/form-data">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="qpAction" value="add">
                <input type="hidden" name="id" id="qpId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Course *</label>
                            <select class="form-select" name="course_id" id="qpCourseId"
                                    data-course-select data-semester-target="#qpSemesterId" data-subject-target="#qpSubjectId" required>
                                <option value="">-- Select Course --</option>
                                <?php foreach ($allCourses as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= e($c['course_code'] . ' - ' . $c['course_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Semester *</label>
                            <select class="form-select" name="semester_id" id="qpSemesterId"
                                    data-semester-select data-course-source="#qpCourseId" data-subject-target="#qpSubjectId" required>
                                <option value="">-- Select Semester --</option>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Subject *</label>
                            <select class="form-select" name="subject_id" id="qpSubjectId" required>
                                <option value="">-- Select Subject --</option>
                            </select>
                        </div>
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small">Question Paper Title *</label>
                            <input type="text" class="form-control" name="title" id="qpTitle" placeholder="e.g. DBMS End Semester Exam 2025" maxlength="200" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Exam Year *</label>
                            <input type="number" class="form-control" name="exam_year" id="qpYear" min="2000" max="2099" value="<?= date('Y') ?>" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Exam Session</label>
                            <select class="form-select" name="exam_session" id="qpSession">
                                <?php foreach ($sessions as $ses): ?>
                                    <option value="<?= e($ses) ?>"><?= e($ses) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-5">
                            <label class="form-label fw-semibold small">University Name</label>
                            <input type="text" class="form-control" name="university_name" id="qpUniversity" placeholder="e.g. Bangalore Central University" maxlength="150">
                        </div>
                        <div class="col-md-3">
                            <label class="form-label fw-semibold small">Status</label>
                            <select class="form-select" name="status" id="qpStatus">
                                <?php foreach ($statuses as $st): ?>
                                    <option value="<?= e($st) ?>"><?= e($st) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small" id="qpPdfLabel">Select PDF File * (Max 25 MB)</label>
                            <input type="file" class="form-control" name="pdf_file" id="qpPdfFile" accept="application/pdf,.pdf">
                            <div class="form-text small" id="qpPdfHelp">Upload the scanned or digital PDF question paper.</div>
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="qpSubmitBtn">Upload Paper</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View QP Modal -->
<div class="modal fade" id="qpViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-file-text text-primary me-2"></i>Question Paper Details</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="qpViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$autoOpenAdd = (isset($_GET['open']) && $_GET['open'] === 'add') ? 'true' : 'false';
$extraScripts = <<<HTML
<script>
function openQpModal() {
    document.getElementById('qpModalTitle').textContent = 'Upload Question Paper';
    document.getElementById('qpAction').value = 'add';
    document.getElementById('qpId').value = '';
    document.getElementById('qpCourseId').value = '';
    document.getElementById('qpSemesterId').innerHTML = '<option value="">-- Select Semester --</option>';
    document.getElementById('qpSubjectId').innerHTML = '<option value="">-- Select Subject --</option>';
    document.getElementById('qpTitle').value = '';
    document.getElementById('qpYear').value = new Date().getFullYear();
    document.getElementById('qpSession').value = 'May/June';
    document.getElementById('qpUniversity').value = '';
    document.getElementById('qpStatus').value = 'Published';
    document.getElementById('qpPdfFile').value = '';
    document.getElementById('qpPdfFile').setAttribute('required', 'required');
    document.getElementById('qpPdfLabel').textContent = 'Select PDF File * (Max 25 MB)';
    document.getElementById('qpPdfHelp').textContent = 'Upload the scanned or digital PDF question paper.';
    document.getElementById('qpSubmitBtn').textContent = 'Upload Paper';
}

async function editQp(qp) {
    document.getElementById('qpModalTitle').textContent = 'Edit Question Paper';
    document.getElementById('qpAction').value = 'edit';
    document.getElementById('qpId').value = qp.id;
    document.getElementById('qpCourseId').value = qp.course_id;
    await window.loadSemestersForCourse(qp.course_id, document.getElementById('qpSemesterId'), qp.semester_id);
    await window.loadSubjectsForSemester(qp.course_id, qp.semester_id, document.getElementById('qpSubjectId'), qp.subject_id);
    document.getElementById('qpTitle').value = qp.title;
    document.getElementById('qpYear').value = qp.exam_year;
    document.getElementById('qpSession').value = qp.exam_session;
    document.getElementById('qpUniversity').value = qp.university_name || '';
    document.getElementById('qpStatus').value = qp.status;
    document.getElementById('qpPdfFile').value = '';
    document.getElementById('qpPdfFile').removeAttribute('required');
    document.getElementById('qpPdfLabel').textContent = 'Replace PDF File (Optional)';
    document.getElementById('qpPdfHelp').textContent = 'Current file: ' + qp.file_name;
    document.getElementById('qpSubmitBtn').textContent = 'Update Paper';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('qpFormModal')).show();
}

function viewQp(qp) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    document.getElementById('qpViewBody').innerHTML = `
        <div class="mb-2">
            <span class="dm-code-pill">\${esc(qp.course_code)}</span>
            <span class="dm-badge badge-dm-info ms-1">\${esc(qp.semester_name)}</span>
            <span class="dm-badge badge-dm-teal ms-1">\${esc(qp.exam_year)} (\${esc(qp.exam_session)})</span>
        </div>
        <h5 class="fw-bold mb-1">\${esc(qp.title)}</h5>
        <div class="small text-muted mb-3">\${esc(qp.subject_code)} - \${esc(qp.subject_name)} &bull; \${esc(qp.university_name || 'University N/A')}</div>
        <div class="ratio ratio-16x9 border rounded-3 overflow-hidden mb-3">
            <iframe src="view_pdf.php?type=question_paper&id=\${encodeURIComponent(qp.id)}" title="Question Paper Preview"></iframe>
        </div>
        <div class="d-flex gap-2">
            <a href="view_pdf.php?type=question_paper&id=\${encodeURIComponent(qp.id)}" target="_blank" class="btn btn-sm btn-dm-primary"><i class="bi bi-box-arrow-up-right me-1"></i>Open Fullscreen</a>
            <a href="view_pdf.php?type=question_paper&id=\${encodeURIComponent(qp.id)}&download=1" class="btn btn-sm btn-dm-outline"><i class="bi bi-download me-1"></i>Download PDF</a>
        </div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('qpViewModal')).show();
}

document.addEventListener('DOMContentLoaded', () => {
    if ({$autoOpenAdd}) {
        openQpModal();
        bootstrap.Modal.getOrCreateInstance(document.getElementById('qpFormModal')).show();
    }
});
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

