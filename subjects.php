<?php
/**
 * DegreeMate - Subject Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allCourses = $pdo->query('SELECT id, course_code, course_name FROM courses ORDER BY course_code ASC')->fetchAll();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('subjects.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id          = (int)($_POST['id'] ?? 0);
        $courseId    = (int)($_POST['course_id'] ?? 0);
        $semesterId  = (int)($_POST['semester_id'] ?? 0);
        $subjectCode = strtoupper(trim((string)($_POST['subject_code'] ?? '')));
        $subjectName = trim((string)($_POST['subject_name'] ?? ''));
        $credits     = max(1, min(12, (int)($_POST['credits'] ?? 4)));
        $description = trim((string)($_POST['description'] ?? ''));
        $status      = in_array($_POST['status'] ?? '', ['Active', 'Inactive'], true) ? $_POST['status'] : 'Active';

        if ($courseId <= 0 || $semesterId <= 0 || $subjectCode === '' || $subjectName === '') {
            setFlash('danger', 'Course, Semester, Subject Code, and Subject Name are required.');
            redirect('subjects.php');
        }

        // Verify semester belongs to course
        $chk = $pdo->prepare('SELECT id FROM semesters WHERE id = ? AND course_id = ?');
        $chk->execute([$semesterId, $courseId]);
        if (!$chk->fetch()) {
            setFlash('danger', 'Selected semester does not belong to the chosen course.');
            redirect('subjects.php');
        }

        try {
            if ($action === 'add') {
                $stmt = $pdo->prepare('
                    INSERT INTO subjects (course_id, semester_id, subject_code, subject_name, credits, description, status)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                ');
                $stmt->execute([$courseId, $semesterId, $subjectCode, $subjectName, $credits, $description, $status]);
                setFlash('success', "Subject '{$subjectCode}' added successfully.");
            } else {
                $stmt = $pdo->prepare('
                    UPDATE subjects
                    SET course_id = ?, semester_id = ?, subject_code = ?, subject_name = ?, credits = ?, description = ?, status = ?
                    WHERE id = ?
                ');
                $stmt->execute([$courseId, $semesterId, $subjectCode, $subjectName, $credits, $description, $status, $id]);
                setFlash('success', "Subject '{$subjectCode}' updated successfully.");
            }
        } catch (PDOException $e) {
            if ($e->getCode() === '23000') {
                setFlash('danger', "Subject code '{$subjectCode}' already exists in this course.");
            } else {
                setFlash('danger', 'Database error while saving subject.');
            }
        }
        redirect('subjects.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            $stmt = $pdo->prepare('DELETE FROM subjects WHERE id = ?');
            $stmt->execute([$id]);
            setFlash('success', 'Subject deleted successfully.');
        }
        redirect('subjects.php');
    }
}

// Filters
$search = trim((string)($_GET['search'] ?? ''));
$courseFilter = (int)($_GET['course_id'] ?? 0);
$semesterFilter = (int)($_GET['semester_id'] ?? 0);
$statusFilter = trim((string)($_GET['status'] ?? ''));
$page = max(1, (int)($_GET['page'] ?? 1));

$filterSemesters = [];
if ($courseFilter > 0) {
    $semStmt = $pdo->prepare('SELECT id, semester_name FROM semesters WHERE course_id = ? ORDER BY semester_number ASC');
    $semStmt->execute([$courseFilter]);
    $filterSemesters = $semStmt->fetchAll();
}

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(sub.subject_code LIKE ? OR sub.subject_name LIKE ? OR sub.description LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like);
}
if ($courseFilter > 0) {
    $where[] = 'sub.course_id = ?';
    $params[] = $courseFilter;
}
if ($semesterFilter > 0) {
    $where[] = 'sub.semester_id = ?';
    $params[] = $semesterFilter;
}
if (in_array($statusFilter, ['Active', 'Inactive'], true)) {
    $where[] = 'sub.status = ?';
    $params[] = $statusFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM subjects sub {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT sub.*, c.course_code, c.course_name, s.semester_name, s.semester_number,
           (SELECT COUNT(*) FROM study_materials m WHERE m.subject_id = sub.id) AS material_count,
           (SELECT COUNT(*) FROM quizzes q WHERE q.subject_id = sub.id) AS quiz_count
    FROM subjects sub
    JOIN courses c ON c.id = sub.course_id
    JOIN semesters s ON s.id = sub.semester_id
    {$whereSql}
    ORDER BY c.id ASC, s.semester_number ASC, sub.subject_code ASC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$subjects = $stmt->fetchAll();

$pageTitle = 'Subject Management';
$pageSubtitle = 'Manage subjects mapped to courses and semesters';
$activePage = 'subjects';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="subjects.php" class="row g-2 align-items-end">
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Search</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Code or subject title...">
            </div>
        </div>
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Course</label>
            <select name="course_id" id="filterSubCourse" class="form-select form-select-sm"
                    data-course-select data-semester-target="#filterSubSemester" data-semester-placeholder="All Semesters">
                <option value="">All Courses</option>
                <?php foreach ($allCourses as $c): ?>
                    <option value="<?= (int)$c['id'] ?>" <?= $courseFilter === (int)$c['id'] ? 'selected' : '' ?>>
                        <?= e($c['course_code'] . ' - ' . $c['course_name']) ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Semester</label>
            <select name="semester_id" id="filterSubSemester" class="form-select form-select-sm">
                <option value="">All Semesters</option>
                <?php foreach ($filterSemesters as $fs): ?>
                    <option value="<?= (int)$fs['id'] ?>" <?= $semesterFilter === (int)$fs['id'] ? 'selected' : '' ?>>
                        <?= e($fs['semester_name']) ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-1">
            <label class="form-label small fw-semibold text-muted mb-1">Status</label>
            <select name="status" class="form-select form-select-sm">
                <option value="">All</option>
                <option value="Active" <?= $statusFilter === 'Active' ? 'selected' : '' ?>>Active</option>
                <option value="Inactive" <?= $statusFilter === 'Inactive' ? 'selected' : '' ?>>Inactive</option>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="subjects.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#subjectFormModal" onclick="openSubjectModal()">
                <i class="bi bi-plus-lg me-1"></i>Add
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Subjects <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> total)</span></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Code</th>
                    <th>Subject Name</th>
                    <th>Course &amp; Semester</th>
                    <th>Credits</th>
                    <th>Content</th>
                    <th>Status</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$subjects): ?>
                    <tr><td colspan="7" class="text-center text-muted py-5">No subjects found.</td></tr>
                <?php else: ?>
                    <?php foreach ($subjects as $sub): ?>
                        <tr>
                            <td><span class="dm-code-pill"><?= e($sub['subject_code']) ?></span></td>
                            <td>
                                <div class="fw-semibold text-dark"><?= e($sub['subject_name']) ?></div>
                                <div class="small text-muted text-truncate" style="max-width: 280px;"><?= e($sub['description']) ?></div>
                            </td>
                            <td class="small">
                                <span class="fw-semibold text-dark"><?= e($sub['course_code']) ?></span>
                                <span class="text-muted">&bull; <?= e($sub['semester_name']) ?></span>
                            </td>
                            <td class="small fw-semibold"><?= (int)$sub['credits'] ?> Cr</td>
                            <td class="small">
                                <span class="dm-badge badge-dm-teal me-1"><?= (int)$sub['material_count'] ?> PDFs</span>
                                <span class="dm-badge badge-dm-info"><?= (int)$sub['quiz_count'] ?> Quizzes</span>
                            </td>
                            <td><span class="dm-badge <?= badgeClass($sub['status']) ?>"><?= e($sub['status']) ?></span></td>
                            <td class="text-end text-nowrap">
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View"
                                        onclick='viewSubject(<?= json_encode($sub, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editSubject(<?= json_encode($sub, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$sub['id'] ?>"
                                        data-label="<?= e($sub['subject_code'] . ' - ' . $sub['subject_name']) ?>"
                                        data-url="subjects.php">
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
        <div class="small text-muted">Showing <?= count($subjects) ?> of <?= $pagination['total_rows'] ?> subjects</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Subject Modal -->
<div class="modal fade" id="subjectFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="subjectModalTitle">Add Subject</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="subjects.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="subFormAction" value="add">
                <input type="hidden" name="id" id="subId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Course *</label>
                            <select class="form-select" name="course_id" id="subCourseId"
                                    data-course-select data-semester-target="#subSemesterId" required>
                                <option value="">-- Select Course --</option>
                                <?php foreach ($allCourses as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= e($c['course_code'] . ' - ' . $c['course_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Semester *</label>
                            <select class="form-select" name="semester_id" id="subSemesterId" required>
                                <option value="">-- Select Semester --</option>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Subject Code *</label>
                            <input type="text" class="form-control text-uppercase" name="subject_code" id="subCode" placeholder="BCA101" maxlength="30" required>
                        </div>
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small">Subject Name *</label>
                            <input type="text" class="form-control" name="subject_name" id="subName" placeholder="Programming in C" maxlength="150" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Credits</label>
                            <input type="number" class="form-control" name="credits" id="subCredits" min="1" max="12" value="4">
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Status</label>
                            <select class="form-select" name="status" id="subStatus">
                                <option value="Active">Active</option>
                                <option value="Inactive">Inactive</option>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Description / Syllabus Summary</label>
                            <textarea class="form-control" name="description" id="subDescription" rows="3"></textarea>
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="subSubmitBtn">Save Subject</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Modal -->
<div class="modal fade" id="subjectViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-book-half text-success me-2"></i>Subject Details</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="subjectViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$extraScripts = <<<'HTML'
<script>
function openSubjectModal() {
    document.getElementById('subjectModalTitle').textContent = 'Add Subject';
    document.getElementById('subFormAction').value = 'add';
    document.getElementById('subId').value = '';
    document.getElementById('subCourseId').value = '';
    document.getElementById('subSemesterId').innerHTML = '<option value="">-- Select Semester --</option>';
    document.getElementById('subCode').value = '';
    document.getElementById('subName').value = '';
    document.getElementById('subCredits').value = '4';
    document.getElementById('subStatus').value = 'Active';
    document.getElementById('subDescription').value = '';
    document.getElementById('subSubmitBtn').textContent = 'Add Subject';
}

async function editSubject(sub) {
    document.getElementById('subjectModalTitle').textContent = 'Edit Subject';
    document.getElementById('subFormAction').value = 'edit';
    document.getElementById('subId').value = sub.id;
    document.getElementById('subCourseId').value = sub.course_id;
    await window.loadSemestersForCourse(sub.course_id, document.getElementById('subSemesterId'), sub.semester_id);
    document.getElementById('subCode').value = sub.subject_code;
    document.getElementById('subName').value = sub.subject_name;
    document.getElementById('subCredits').value = sub.credits;
    document.getElementById('subStatus').value = sub.status;
    document.getElementById('subDescription').value = sub.description || '';
    document.getElementById('subSubmitBtn').textContent = 'Update Subject';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('subjectFormModal')).show();
}

function viewSubject(sub) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    document.getElementById('subjectViewBody').innerHTML = `
        <div class="mb-2">
            <span class="dm-code-pill">${esc(sub.subject_code)}</span>
            <span class="dm-badge badge-dm-info ms-1">${esc(sub.course_code)} &bull; ${esc(sub.semester_name)}</span>
        </div>
        <h5 class="fw-bold mb-2">${esc(sub.subject_name)}</h5>
        <p class="text-muted small mb-3">${esc(sub.description || 'No description provided.')}</p>
        <div class="d-flex flex-wrap gap-2">
            <span class="dm-badge badge-dm-secondary">${esc(sub.credits)} Credits</span>
            <span class="dm-badge badge-dm-teal">${esc(sub.material_count)} Materials</span>
            <span class="dm-badge badge-dm-info">${esc(sub.quiz_count)} Quizzes</span>
            <span class="dm-badge ${sub.status === 'Active' ? 'badge-dm-success' : 'badge-dm-danger'}">${esc(sub.status)}</span>
        </div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('subjectViewModal')).show();
}
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

