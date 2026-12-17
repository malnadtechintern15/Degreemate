<?php
/**
 * DegreeMate - Semester Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allCourses = $pdo->query('SELECT id, course_code, course_name FROM courses ORDER BY course_code ASC')->fetchAll();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('semesters.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id             = (int)($_POST['id'] ?? 0);
        $courseId       = (int)($_POST['course_id'] ?? 0);
        $semesterNumber = max(1, min(12, (int)($_POST['semester_number'] ?? 1)));
        $semesterName   = trim((string)($_POST['semester_name'] ?? ''));
        $description    = trim((string)($_POST['description'] ?? ''));
        $status         = in_array($_POST['status'] ?? '', ['Active', 'Inactive'], true) ? $_POST['status'] : 'Active';

        if ($semesterName === '') {
            $semesterName = 'Semester ' . $semesterNumber;
        }

        if ($courseId <= 0) {
            setFlash('danger', 'Please select a valid course.');
            redirect('semesters.php');
        }

        try {
            if ($action === 'add') {
                $stmt = $pdo->prepare('
                    INSERT INTO semesters (course_id, semester_number, semester_name, description, status)
                    VALUES (?, ?, ?, ?, ?)
                ');
                $stmt->execute([$courseId, $semesterNumber, $semesterName, $description, $status]);
                setFlash('success', "'{$semesterName}' added successfully.");
            } else {
                $stmt = $pdo->prepare('
                    UPDATE semesters
                    SET course_id = ?, semester_number = ?, semester_name = ?, description = ?, status = ?
                    WHERE id = ?
                ');
                $stmt->execute([$courseId, $semesterNumber, $semesterName, $description, $status, $id]);
                setFlash('success', "'{$semesterName}' updated successfully.");
            }
        } catch (PDOException $e) {
            if ($e->getCode() === '23000') {
                setFlash('danger', "Semester {$semesterNumber} already exists for the selected course.");
            } else {
                setFlash('danger', 'Database error while saving semester.');
            }
        }
        redirect('semesters.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            try {
                $stmt = $pdo->prepare('DELETE FROM semesters WHERE id = ?');
                $stmt->execute([$id]);
                setFlash('success', 'Semester deleted successfully.');
            } catch (PDOException $e) {
                setFlash('danger', 'Cannot delete semester because students are assigned to it.');
            }
        }
        redirect('semesters.php');
    }
}

// Search & Filter
$search = trim((string)($_GET['search'] ?? ''));
$courseFilter = (int)($_GET['course_id'] ?? 0);
$statusFilter = trim((string)($_GET['status'] ?? ''));
$page = max(1, (int)($_GET['page'] ?? 1));

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(s.semester_name LIKE ? OR s.description LIKE ? OR c.course_code LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like);
}
if ($courseFilter > 0) {
    $where[] = 's.course_id = ?';
    $params[] = $courseFilter;
}
if (in_array($statusFilter, ['Active', 'Inactive'], true)) {
    $where[] = 's.status = ?';
    $params[] = $statusFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM semesters s JOIN courses c ON c.id = s.course_id {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT s.*, c.course_code, c.course_name,
           (SELECT COUNT(*) FROM subjects sub WHERE sub.semester_id = s.id) AS subject_count,
           (SELECT COUNT(*) FROM study_materials m WHERE m.semester_id = s.id) AS material_count
    FROM semesters s
    JOIN courses c ON c.id = s.course_id
    {$whereSql}
    ORDER BY c.id ASC, s.semester_number ASC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$semesters = $stmt->fetchAll();

$pageTitle = 'Semester Management';
$pageSubtitle = 'Configure academic semesters linked to each degree course';
$activePage = 'semesters';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="semesters.php" class="row g-2 align-items-end">
        <div class="col-md-4">
            <label class="form-label small fw-semibold text-muted mb-1">Search</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Semester name or focus area...">
            </div>
        </div>
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Course</label>
            <select name="course_id" class="form-select form-select-sm">
                <option value="">All Courses</option>
                <?php foreach ($allCourses as $c): ?>
                    <option value="<?= (int)$c['id'] ?>" <?= $courseFilter === (int)$c['id'] ? 'selected' : '' ?>>
                        <?= e($c['course_code'] . ' - ' . $c['course_name']) ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Status</label>
            <select name="status" class="form-select form-select-sm">
                <option value="">All</option>
                <option value="Active" <?= $statusFilter === 'Active' ? 'selected' : '' ?>>Active</option>
                <option value="Inactive" <?= $statusFilter === 'Inactive' ? 'selected' : '' ?>>Inactive</option>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="semesters.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#semesterFormModal" onclick="openSemesterModal()">
                <i class="bi bi-plus-lg me-1"></i>Add
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Semesters <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> total)</span></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Course</th>
                    <th>Sem #</th>
                    <th>Semester Name</th>
                    <th>Academic Focus</th>
                    <th>Resources</th>
                    <th>Status</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$semesters): ?>
                    <tr><td colspan="7" class="text-center text-muted py-5">No semesters found.</td></tr>
                <?php else: ?>
                    <?php foreach ($semesters as $s): ?>
                        <tr>
                            <td><span class="dm-code-pill"><?= e($s['course_code']) ?></span></td>
                            <td class="fw-bold">#<?= (int)$s['semester_number'] ?></td>
                            <td class="fw-semibold text-dark"><?= e($s['semester_name']) ?></td>
                            <td class="small text-muted"><?= e($s['description'] ?: '—') ?></td>
                            <td class="small">
                                <span class="dm-badge badge-dm-teal me-1"><?= (int)$s['subject_count'] ?> Subjects</span>
                                <span class="dm-badge badge-dm-info"><?= (int)$s['material_count'] ?> PDFs</span>
                            </td>
                            <td><span class="dm-badge <?= badgeClass($s['status']) ?>"><?= e($s['status']) ?></span></td>
                            <td class="text-end text-nowrap">
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View"
                                        onclick='viewSemester(<?= json_encode($s, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editSemester(<?= json_encode($s, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$s['id'] ?>"
                                        data-label="<?= e($s['course_code'] . ' - ' . $s['semester_name']) ?>"
                                        data-url="semesters.php">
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
        <div class="small text-muted">Showing <?= count($semesters) ?> of <?= $pagination['total_rows'] ?> semesters</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Modal -->
<div class="modal fade" id="semesterFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="semesterModalTitle">Add Semester</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="semesters.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="semAction" value="add">
                <input type="hidden" name="id" id="semId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Course *</label>
                            <select class="form-select" name="course_id" id="semCourseId" required>
                                <option value="">-- Select Course --</option>
                                <?php foreach ($allCourses as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= e($c['course_code'] . ' - ' . $c['course_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Semester # *</label>
                            <input type="number" class="form-control" name="semester_number" id="semNumber" min="1" max="12" value="1" required>
                        </div>
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small">Semester Name *</label>
                            <input type="text" class="form-control" name="semester_name" id="semName" placeholder="e.g. Semester 1" maxlength="60" required>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Academic Focus / Description</label>
                            <input type="text" class="form-control" name="description" id="semDesc" placeholder="Key subjects or semester focus" maxlength="255">
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Status</label>
                            <select class="form-select" name="status" id="semStatus">
                                <option value="Active">Active</option>
                                <option value="Inactive">Inactive</option>
                            </select>
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="semSubmitBtn">Save Semester</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Modal -->
<div class="modal fade" id="semesterViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-calendar3-range text-primary me-2"></i>Semester Details</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="semesterViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$extraScripts = <<<'HTML'
<script>
function openSemesterModal() {
    document.getElementById('semesterModalTitle').textContent = 'Add Semester';
    document.getElementById('semAction').value = 'add';
    document.getElementById('semId').value = '';
    document.getElementById('semCourseId').value = '';
    document.getElementById('semNumber').value = '1';
    document.getElementById('semName').value = 'Semester 1';
    document.getElementById('semDesc').value = '';
    document.getElementById('semStatus').value = 'Active';
    document.getElementById('semSubmitBtn').textContent = 'Add Semester';
}

function editSemester(s) {
    document.getElementById('semesterModalTitle').textContent = 'Edit Semester';
    document.getElementById('semAction').value = 'edit';
    document.getElementById('semId').value = s.id;
    document.getElementById('semCourseId').value = s.course_id;
    document.getElementById('semNumber').value = s.semester_number;
    document.getElementById('semName').value = s.semester_name;
    document.getElementById('semDesc').value = s.description || '';
    document.getElementById('semStatus').value = s.status;
    document.getElementById('semSubmitBtn').textContent = 'Update Semester';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('semesterFormModal')).show();
}

function viewSemester(s) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    document.getElementById('semesterViewBody').innerHTML = `
        <div class="mb-2"><span class="dm-code-pill">${esc(s.course_code)}</span> <span class="text-muted small ms-1">${esc(s.course_name)}</span></div>
        <h5 class="fw-bold mb-1">${esc(s.semester_name)} (Semester #${esc(s.semester_number)})</h5>
        <p class="text-muted small mb-3">${esc(s.description || 'No description provided.')}</p>
        <div class="d-flex gap-3">
            <span class="dm-badge badge-dm-teal">${esc(s.subject_count)} Subjects</span>
            <span class="dm-badge badge-dm-info">${esc(s.material_count)} Study Materials</span>
            <span class="dm-badge ${s.status === 'Active' ? 'badge-dm-success' : 'badge-dm-danger'}">${esc(s.status)}</span>
        </div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('semesterViewModal')).show();
}
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

