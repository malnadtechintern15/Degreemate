<?php
/**
 * DegreeMate - Course Management (BCA, B.Com, BBA, BA, B.Sc)
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();

// Handle POST Actions (Add, Edit, Delete)
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('courses.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id             = (int)($_POST['id'] ?? 0);
        $courseCode     = strtoupper(trim((string)($_POST['course_code'] ?? '')));
        $courseName     = trim((string)($_POST['course_name'] ?? ''));
        $description    = trim((string)($_POST['description'] ?? ''));
        $durationYears  = max(1, min(6, (int)($_POST['duration_years'] ?? 3)));
        $totalSemesters = max(1, min(12, (int)($_POST['total_semesters'] ?? 6)));
        $status         = in_array($_POST['status'] ?? '', ['Active', 'Inactive'], true) ? $_POST['status'] : 'Active';

        if ($courseCode === '' || $courseName === '') {
            setFlash('danger', 'Course code and course name are required.');
            redirect('courses.php');
        }

        if (!preg_match('/^[A-Z0-9_-]{2,20}$/', $courseCode)) {
            setFlash('danger', 'Course code must be 2–20 uppercase letters, digits, hyphens, or underscores.');
            redirect('courses.php');
        }

        try {
            if ($action === 'add') {
                $stmt = $pdo->prepare('
                    INSERT INTO courses (course_code, course_name, description, duration_years, total_semesters, status)
                    VALUES (?, ?, ?, ?, ?, ?)
                ');
                $stmt->execute([$courseCode, $courseName, $description, $durationYears, $totalSemesters, $status]);
                setFlash('success', "Course '{$courseCode}' added successfully.");
            } else {
                $stmt = $pdo->prepare('
                    UPDATE courses
                    SET course_code = ?, course_name = ?, description = ?, duration_years = ?, total_semesters = ?, status = ?
                    WHERE id = ?
                ');
                $stmt->execute([$courseCode, $courseName, $description, $durationYears, $totalSemesters, $status, $id]);
                setFlash('success', "Course '{$courseCode}' updated successfully.");
            }
        } catch (PDOException $e) {
            if ($e->getCode() === '23000') {
                setFlash('danger', "Course code '{$courseCode}' already exists.");
            } else {
                setFlash('danger', 'Database error while saving course.');
            }
        }
        redirect('courses.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            try {
                $stmt = $pdo->prepare('DELETE FROM courses WHERE id = ?');
                $stmt->execute([$id]);
                setFlash('success', 'Course deleted successfully.');
            } catch (PDOException $e) {
                setFlash('danger', 'Cannot delete this course because students are currently enrolled in it.');
            }
        }
        redirect('courses.php');
    }
}

// Search & Filter
$search = trim((string)($_GET['search'] ?? ''));
$statusFilter = trim((string)($_GET['status'] ?? ''));
$page = max(1, (int)($_GET['page'] ?? 1));

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(c.course_code LIKE ? OR c.course_name LIKE ? OR c.description LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like);
}
if (in_array($statusFilter, ['Active', 'Inactive'], true)) {
    $where[] = 'c.status = ?';
    $params[] = $statusFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM courses c {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT c.*,
           (SELECT COUNT(*) FROM semesters s WHERE s.course_id = c.id) AS semester_count,
           (SELECT COUNT(*) FROM subjects sub WHERE sub.course_id = c.id) AS subject_count,
           (SELECT COUNT(*) FROM students st WHERE st.course_id = c.id) AS student_count
    FROM courses c
    {$whereSql}
    ORDER BY c.id ASC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$courses = $stmt->fetchAll();

$pageTitle = 'Course Management';
$pageSubtitle = 'Manage degree programs (BCA, B.Com, BBA, BA, B.Sc) and academic durations';
$activePage = 'courses';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<!-- Filter & Action Bar -->
<div class="dm-filter-bar">
    <form method="GET" action="courses.php" class="row g-2 align-items-end">
        <div class="col-md-5">
            <label class="form-label small fw-semibold text-muted mb-1">Search Courses</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Search by code (BCA, BCOM...) or name">
            </div>
        </div>
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Status</label>
            <select name="status" class="form-select form-select-sm">
                <option value="">All Statuses</option>
                <option value="Active" <?= $statusFilter === 'Active' ? 'selected' : '' ?>>Active</option>
                <option value="Inactive" <?= $statusFilter === 'Inactive' ? 'selected' : '' ?>>Inactive</option>
            </select>
        </div>
        <div class="col-md-4 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="courses.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#courseFormModal" onclick="openCourseModal()">
                <i class="bi bi-plus-lg me-1"></i>Add Course
            </button>
        </div>
    </form>
</div>

<!-- Courses Table -->
<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Courses List <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> total)</span></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>#</th>
                    <th>Code</th>
                    <th>Course Name</th>
                    <th>Duration</th>
                    <th>Linked Data</th>
                    <th>Status</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$courses): ?>
                    <tr><td colspan="7" class="text-center text-muted py-5">No courses found matching your criteria.</td></tr>
                <?php else: ?>
                    <?php foreach ($courses as $c): ?>
                        <tr>
                            <td class="text-muted small"><?= (int)$c['id'] ?></td>
                            <td><span class="dm-code-pill"><?= e($c['course_code']) ?></span></td>
                            <td>
                                <div class="fw-semibold text-dark"><?= e($c['course_name']) ?></div>
                                <div class="small text-muted text-truncate" style="max-width: 320px;"><?= e($c['description']) ?></div>
                            </td>
                            <td class="small">
                                <div><?= (int)$c['duration_years'] ?> Years</div>
                                <div class="text-muted"><?= (int)$c['total_semesters'] ?> Semesters</div>
                            </td>
                            <td class="small">
                                <span class="dm-badge badge-dm-info me-1"><?= (int)$c['semester_count'] ?> Sem</span>
                                <span class="dm-badge badge-dm-teal me-1"><?= (int)$c['subject_count'] ?> Sub</span>
                                <span class="dm-badge badge-dm-secondary"><?= (int)$c['student_count'] ?> Std</span>
                            </td>
                            <td><span class="dm-badge <?= badgeClass($c['status']) ?>"><?= e($c['status']) ?></span></td>
                            <td class="text-end text-nowrap">
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View Details"
                                        onclick='viewCourse(<?= json_encode($c, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editCourse(<?= json_encode($c, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$c['id'] ?>"
                                        data-label="<?= e($c['course_code'] . ' - ' . $c['course_name']) ?>"
                                        data-url="courses.php">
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
        <div class="small text-muted">Showing <?= count($courses) ?> of <?= $pagination['total_rows'] ?> courses</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Course Modal -->
<div class="modal fade" id="courseFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="courseModalTitle">Add New Course</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="courses.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="courseFormAction" value="add">
                <input type="hidden" name="id" id="courseId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Course Code *</label>
                            <input type="text" class="form-control text-uppercase" name="course_code" id="courseCode" placeholder="e.g. BCA" maxlength="20" required>
                        </div>
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small">Course Name *</label>
                            <input type="text" class="form-control" name="course_name" id="courseName" placeholder="Bachelor of Computer Applications" maxlength="150" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Duration (Years) *</label>
                            <input type="number" class="form-control" name="duration_years" id="courseDuration" min="1" max="6" value="3" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Total Semesters *</label>
                            <input type="number" class="form-control" name="total_semesters" id="courseSemesters" min="1" max="12" value="6" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Status</label>
                            <select class="form-select" name="status" id="courseStatus">
                                <option value="Active">Active</option>
                                <option value="Inactive">Inactive</option>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Description</label>
                            <textarea class="form-control" name="description" id="courseDescription" rows="3" placeholder="Brief overview of the degree program..."></textarea>
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="courseSubmitBtn">Save Course</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Course Modal -->
<div class="modal fade" id="courseViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-journal-bookmark text-success me-2"></i>Course Details</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="courseViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$extraScripts = <<<'HTML'
<script>
function openCourseModal() {
    document.getElementById('courseModalTitle').textContent = 'Add New Course';
    document.getElementById('courseFormAction').value = 'add';
    document.getElementById('courseId').value = '';
    document.getElementById('courseCode').value = '';
    document.getElementById('courseName').value = '';
    document.getElementById('courseDuration').value = '3';
    document.getElementById('courseSemesters').value = '6';
    document.getElementById('courseStatus').value = 'Active';
    document.getElementById('courseDescription').value = '';
    document.getElementById('courseSubmitBtn').textContent = 'Add Course';
}

function editCourse(c) {
    document.getElementById('courseModalTitle').textContent = 'Edit Course';
    document.getElementById('courseFormAction').value = 'edit';
    document.getElementById('courseId').value = c.id;
    document.getElementById('courseCode').value = c.course_code;
    document.getElementById('courseName').value = c.course_name;
    document.getElementById('courseDuration').value = c.duration_years;
    document.getElementById('courseSemesters').value = c.total_semesters;
    document.getElementById('courseStatus').value = c.status;
    document.getElementById('courseDescription').value = c.description || '';
    document.getElementById('courseSubmitBtn').textContent = 'Update Course';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('courseFormModal')).show();
}

function viewCourse(c) {
    const esc = (s) => { const d = document.createElement('div'); d.textContent = s ?? ''; return d.innerHTML; };
    document.getElementById('courseViewBody').innerHTML = `
        <div class="mb-3">
            <span class="dm-code-pill">${esc(c.course_code)}</span>
            <span class="dm-badge ${c.status === 'Active' ? 'badge-dm-success' : 'badge-dm-danger'} ms-2">${esc(c.status)}</span>
        </div>
        <h5 class="fw-bold mb-2">${esc(c.course_name)}</h5>
        <p class="text-muted small mb-3">${esc(c.description || 'No description provided.')}</p>
        <div class="row g-2 text-center bg-light rounded-3 p-3">
            <div class="col-4"><div class="fw-bold fs-5">${esc(c.duration_years)} Yrs</div><div class="small text-muted">Duration</div></div>
            <div class="col-4"><div class="fw-bold fs-5">${esc(c.semester_count)}</div><div class="small text-muted">Semesters</div></div>
            <div class="col-4"><div class="fw-bold fs-5">${esc(c.subject_count)}</div><div class="small text-muted">Subjects</div></div>
        </div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('courseViewModal')).show();
}
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

