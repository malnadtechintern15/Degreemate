<?php
/**
 * DegreeMate - Student Account Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allCourses = $pdo->query('SELECT id, course_code, course_name FROM courses ORDER BY course_code ASC')->fetchAll();
$statuses = ['Active', 'Pending', 'Suspended'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('students.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id         = (int)($_POST['id'] ?? 0);
        $fullName   = trim((string)($_POST['full_name'] ?? ''));
        $email      = strtolower(trim((string)($_POST['email'] ?? '')));
        $phone      = trim((string)($_POST['phone'] ?? ''));
        $rollNumber = strtoupper(trim((string)($_POST['roll_number'] ?? '')));
        $courseId   = (int)($_POST['course_id'] ?? 0);
        $semesterId = (int)($_POST['semester_id'] ?? 0);
        $password   = (string)($_POST['password'] ?? '');
        $status     = in_array($_POST['status'] ?? '', $statuses, true) ? $_POST['status'] : 'Active';

        if ($fullName === '' || $email === '' || $rollNumber === '' || $courseId <= 0 || $semesterId <= 0) {
            setFlash('danger', 'Full Name, Email, Roll Number, Course, and Semester are required.');
            redirect('students.php');
        }

        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            setFlash('danger', 'Please provide a valid email address.');
            redirect('students.php');
        }

        $chk = $pdo->prepare('SELECT id FROM semesters WHERE id = ? AND course_id = ?');
        $chk->execute([$semesterId, $courseId]);
        if (!$chk->fetch()) {
            setFlash('danger', 'Selected semester does not belong to the chosen course.');
            redirect('students.php');
        }

        try {
            if ($action === 'add') {
                if (strlen($password) < 6) {
                    setFlash('danger', 'Password must be at least 6 characters long.');
                    redirect('students.php');
                }
                $hash = password_hash($password, PASSWORD_BCRYPT);
                $stmt = $pdo->prepare('
                    INSERT INTO students (full_name, email, phone, roll_number, course_id, semester_id, password_hash, status)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                ');
                $stmt->execute([$fullName, $email, $phone, $rollNumber, $courseId, $semesterId, $hash, $status]);
                setFlash('success', "Student account '{$fullName}' created successfully.");
            } else {
                if ($password !== '') {
                    if (strlen($password) < 6) {
                        setFlash('danger', 'New password must be at least 6 characters long.');
                        redirect('students.php');
                    }
                    $hash = password_hash($password, PASSWORD_BCRYPT);
                    $stmt = $pdo->prepare('
                        UPDATE students
                        SET full_name = ?, email = ?, phone = ?, roll_number = ?, course_id = ?, semester_id = ?, password_hash = ?, status = ?
                        WHERE id = ?
                    ');
                    $stmt->execute([$fullName, $email, $phone, $rollNumber, $courseId, $semesterId, $hash, $status, $id]);
                } else {
                    $stmt = $pdo->prepare('
                        UPDATE students
                        SET full_name = ?, email = ?, phone = ?, roll_number = ?, course_id = ?, semester_id = ?, status = ?
                        WHERE id = ?
                    ');
                    $stmt->execute([$fullName, $email, $phone, $rollNumber, $courseId, $semesterId, $status, $id]);
                }
                setFlash('success', "Student account '{$fullName}' updated successfully.");
            }
        } catch (PDOException $e) {
            if ($e->getCode() === '23000') {
                setFlash('danger', 'Email address or Roll Number is already registered.');
            } else {
                setFlash('danger', 'Database error while saving student.');
            }
        }
        redirect('students.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            $pdo->prepare('DELETE FROM students WHERE id = ?')->execute([$id]);
            setFlash('success', 'Student account deleted successfully.');
        }
        redirect('students.php');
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
    $sStmt = $pdo->prepare('SELECT id, semester_name FROM semesters WHERE course_id = ? ORDER BY semester_number ASC');
    $sStmt->execute([$courseFilter]);
    $filterSemesters = $sStmt->fetchAll();
}

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(st.full_name LIKE ? OR st.email LIKE ? OR st.roll_number LIKE ? OR st.phone LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like, $like);
}
if ($courseFilter > 0) {
    $where[] = 'st.course_id = ?';
    $params[] = $courseFilter;
}
if ($semesterFilter > 0) {
    $where[] = 'st.semester_id = ?';
    $params[] = $semesterFilter;
}
if (in_array($statusFilter, $statuses, true)) {
    $where[] = 'st.status = ?';
    $params[] = $statusFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM students st {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT st.id, st.full_name, st.email, st.phone, st.roll_number, st.course_id, st.semester_id,
           st.status, st.last_active, st.created_at,
           c.course_code, c.course_name, s.semester_name,
           (SELECT COUNT(*) FROM bookmarks b WHERE b.student_id = st.id) AS bookmark_count,
           (SELECT COUNT(*) FROM quiz_results qr WHERE qr.student_id = st.id) AS quiz_attempts,
           (SELECT COALESCE(ROUND(AVG(qr.percentage), 1), 0) FROM quiz_results qr WHERE qr.student_id = st.id) AS avg_score
    FROM students st
    JOIN courses c ON c.id = st.course_id
    JOIN semesters s ON s.id = st.semester_id
    {$whereSql}
    ORDER BY st.id DESC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$students = $stmt->fetchAll();

$pageTitle = 'Student Account Management';
$pageSubtitle = 'Register, verify, update, and manage student accounts across courses';
$activePage = 'students';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="students.php" class="row g-2 align-items-end">
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Search Students</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Name, email, roll no...">
            </div>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Course</label>
            <select name="course_id" id="filterStCourse" class="form-select form-select-sm"
                    data-course-select data-semester-target="#filterStSemester" data-semester-placeholder="All Semesters">
                <option value="">All Courses</option>
                <?php foreach ($allCourses as $c): ?>
                    <option value="<?= (int)$c['id'] ?>" <?= $courseFilter === (int)$c['id'] ? 'selected' : '' ?>><?= e($c['course_code']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Semester</label>
            <select name="semester_id" id="filterStSemester" class="form-select form-select-sm">
                <option value="">All Semesters</option>
                <?php foreach ($filterSemesters as $fs): ?>
                    <option value="<?= (int)$fs['id'] ?>" <?= $semesterFilter === (int)$fs['id'] ? 'selected' : '' ?>><?= e($fs['semester_name']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Status</label>
            <select name="status" class="form-select form-select-sm">
                <option value="">All Statuses</option>
                <?php foreach ($statuses as $st): ?>
                    <option value="<?= e($st) ?>" <?= $statusFilter === $st ? 'selected' : '' ?>><?= e($st) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="students.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#studentFormModal" onclick="openStudentModal()">
                <i class="bi bi-person-plus me-1"></i>Add Student
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Students Directory <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> students)</span></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Student</th>
                    <th>Roll No</th>
                    <th>Course &amp; Semester</th>
                    <th>Activity</th>
                    <th>Status</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$students): ?>
                    <tr><td colspan="6" class="text-center text-muted py-5">No students found.</td></tr>
                <?php else: ?>
                    <?php foreach ($students as $st): ?>
                        <tr>
                            <td>
                                <div class="fw-semibold text-dark"><?= e($st['full_name']) ?></div>
                                <div class="small text-muted"><?= e($st['email']) ?> <?= $st['phone'] ? ' &bull; ' . e($st['phone']) : '' ?></div>
                            </td>
                            <td><span class="dm-code-pill"><?= e($st['roll_number']) ?></span></td>
                            <td class="small">
                                <span class="fw-semibold text-dark"><?= e($st['course_code']) ?></span>
                                <span class="text-muted">&bull; <?= e($st['semester_name']) ?></span>
                            </td>
                            <td class="small">
                                <span class="dm-badge badge-dm-teal me-1"><?= (int)$st['quiz_attempts'] ?> Quizzes (<?= e($st['avg_score']) ?>%)</span>
                                <span class="dm-badge badge-dm-info"><?= (int)$st['bookmark_count'] ?> Bookmarks</span>
                            </td>
                            <td><span class="dm-badge <?= badgeClass($st['status']) ?>"><?= e($st['status']) ?></span></td>
                            <td class="text-end text-nowrap">
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View"
                                        onclick='viewStudent(<?= json_encode($st, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editStudent(<?= json_encode($st, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$st['id'] ?>"
                                        data-label="<?= e($st['full_name'] . ' (' . $st['roll_number'] . ')') ?>"
                                        data-url="students.php">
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
        <div class="small text-muted">Showing <?= count($students) ?> of <?= $pagination['total_rows'] ?> students</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Student Modal -->
<div class="modal fade" id="studentFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="studentModalTitle">Add Student Account</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="students.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="stAction" value="add">
                <input type="hidden" name="id" id="stId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Full Name *</label>
                            <input type="text" class="form-control" name="full_name" id="stName" maxlength="120" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Roll / Registration No *</label>
                            <input type="text" class="form-control text-uppercase" name="roll_number" id="stRoll" placeholder="BCA2025001" maxlength="40" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Email Address *</label>
                            <input type="email" class="form-control" name="email" id="stEmail" maxlength="150" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Phone Number</label>
                            <input type="text" class="form-control" name="phone" id="stPhone" maxlength="20">
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Course *</label>
                            <select class="form-select" name="course_id" id="stCourseId"
                                    data-course-select data-semester-target="#stSemesterId" required>
                                <option value="">-- Select Course --</option>
                                <?php foreach ($allCourses as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= e($c['course_code'] . ' - ' . $c['course_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Semester *</label>
                            <select class="form-select" name="semester_id" id="stSemesterId" required>
                                <option value="">-- Select Semester --</option>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Account Status</label>
                            <select class="form-select" name="status" id="stStatus">
                                <?php foreach ($statuses as $st): ?>
                                    <option value="<?= e($st) ?>"><?= e($st) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small" id="stPassLabel">Password * (Min 6 characters)</label>
                            <input type="password" class="form-control" name="password" id="stPassword" minlength="6" placeholder="Enter secure password">
                            <div class="form-text small" id="stPassHelp">Stored securely using bcrypt password hashing.</div>
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="stSubmitBtn">Create Student</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Student Modal -->
<div class="modal fade" id="studentViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-person-badge text-primary me-2"></i>Student Profile</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="studentViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$extraScripts = <<<'HTML'
<script>
function openStudentModal() {
    document.getElementById('studentModalTitle').textContent = 'Add Student Account';
    document.getElementById('stAction').value = 'add';
    document.getElementById('stId').value = '';
    document.getElementById('stName').value = '';
    document.getElementById('stRoll').value = '';
    document.getElementById('stEmail').value = '';
    document.getElementById('stPhone').value = '';
    document.getElementById('stCourseId').value = '';
    document.getElementById('stSemesterId').innerHTML = '<option value="">-- Select Semester --</option>';
    document.getElementById('stStatus').value = 'Active';
    document.getElementById('stPassword').value = '';
    document.getElementById('stPassword').setAttribute('required', 'required');
    document.getElementById('stPassLabel').textContent = 'Password * (Min 6 characters)';
    document.getElementById('stPassHelp').textContent = 'Stored securely using bcrypt password hashing.';
    document.getElementById('stSubmitBtn').textContent = 'Create Student';
}

async function editStudent(st) {
    document.getElementById('studentModalTitle').textContent = 'Edit Student Account';
    document.getElementById('stAction').value = 'edit';
    document.getElementById('stId').value = st.id;
    document.getElementById('stName').value = st.full_name;
    document.getElementById('stRoll').value = st.roll_number;
    document.getElementById('stEmail').value = st.email;
    document.getElementById('stPhone').value = st.phone || '';
    document.getElementById('stCourseId').value = st.course_id;
    await window.loadSemestersForCourse(st.course_id, document.getElementById('stSemesterId'), st.semester_id);
    document.getElementById('stStatus').value = st.status;
    document.getElementById('stPassword').value = '';
    document.getElementById('stPassword').removeAttribute('required');
    document.getElementById('stPassLabel').textContent = 'Reset Password (Optional)';
    document.getElementById('stPassHelp').textContent = 'Leave blank to keep existing password.';
    document.getElementById('stSubmitBtn').textContent = 'Update Student';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('studentFormModal')).show();
}

function viewStudent(st) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    document.getElementById('studentViewBody').innerHTML = `
        <div class="d-flex justify-content-between align-items-start mb-3">
            <div>
                <h5 class="fw-bold mb-0">${esc(st.full_name)}</h5>
                <div class="small text-muted">${esc(st.email)}</div>
            </div>
            <span class="dm-code-pill">${esc(st.roll_number)}</span>
        </div>
        <div class="p-3 bg-light rounded-3 small mb-3">
            <div><strong>Course:</strong> ${esc(st.course_code)} - ${esc(st.course_name)}</div>
            <div><strong>Semester:</strong> ${esc(st.semester_name)}</div>
            <div><strong>Phone:</strong> ${esc(st.phone || 'Not provided')}</div>
            <div><strong>Last Active:</strong> ${esc(st.last_active || 'Never')}</div>
        </div>
        <div class="row g-2 text-center">
            <div class="col-4"><div class="p-2 border rounded-3"><div class="fw-bold fs-5">${esc(st.quiz_attempts)}</div><div class="small text-muted">Quizzes</div></div></div>
            <div class="col-4"><div class="p-2 border rounded-3"><div class="fw-bold fs-5">${esc(st.avg_score)}%</div><div class="small text-muted">Avg Score</div></div></div>
            <div class="col-4"><div class="p-2 border rounded-3"><div class="fw-bold fs-5">${esc(st.bookmark_count)}</div><div class="small text-muted">Bookmarks</div></div></div>
        </div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('studentViewModal')).show();
}
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

