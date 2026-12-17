<?php
/**
 * DegreeMate - Study Materials PDF Upload & Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allCourses = $pdo->query('SELECT id, course_code, course_name FROM courses ORDER BY course_code ASC')->fetchAll();
$materialTypes = ['Lecture Notes', 'Syllabus', 'Lab Manual', 'E-Book', 'Reference Guide'];
$statuses = ['Published', 'Draft', 'Archived'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('materials.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id           = (int)($_POST['id'] ?? 0);
        $courseId     = (int)($_POST['course_id'] ?? 0);
        $semesterId   = (int)($_POST['semester_id'] ?? 0);
        $subjectId    = (int)($_POST['subject_id'] ?? 0);
        $title        = trim((string)($_POST['title'] ?? ''));
        $description  = trim((string)($_POST['description'] ?? ''));
        $materialType = in_array($_POST['material_type'] ?? '', $materialTypes, true) ? $_POST['material_type'] : 'Lecture Notes';
        $status       = in_array($_POST['status'] ?? '', $statuses, true) ? $_POST['status'] : 'Published';

        if ($courseId <= 0 || $semesterId <= 0 || $subjectId <= 0 || $title === '') {
            setFlash('danger', 'Course, Semester, Subject, and Title are required.');
            redirect('materials.php');
        }

        // Verify relational integrity and fetch course code for folder organization
        $relStmt = $pdo->prepare('
            SELECT c.course_code
            FROM subjects sub
            JOIN semesters s ON s.id = sub.semester_id
            JOIN courses c ON c.id = sub.course_id
            WHERE sub.id = ? AND sub.semester_id = ? AND sub.course_id = ?
        ');
        $relStmt->execute([$subjectId, $semesterId, $courseId]);
        $relRow = $relStmt->fetch();

        if (!$relRow) {
            setFlash('danger', 'Invalid Course / Semester / Subject combination.');
            redirect('materials.php');
        }

        $courseCode = $relRow['course_code'];

        if ($action === 'add') {
            $upload = handlePdfUpload($_FILES['pdf_file'] ?? [], 'materials', $courseCode);
            if (!$upload['success']) {
                setFlash('danger', $upload['error']);
                redirect('materials.php');
            }

            $stmt = $pdo->prepare('
                INSERT INTO study_materials
                (course_id, semester_id, subject_id, title, description, material_type, file_name, file_path, file_size, uploaded_by, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ');
            $stmt->execute([
                $courseId,
                $semesterId,
                $subjectId,
                $title,
                $description,
                $materialType,
                $upload['file_name'],
                $upload['file_path'],
                $upload['file_size'],
                $_SESSION['admin_id'],
                $status,
            ]);

            setFlash('success', "Study material '{$title}' uploaded to {$upload['file_path']}.");
            redirect('materials.php');
        }

        // Edit existing record
        $existingStmt = $pdo->prepare('SELECT * FROM study_materials WHERE id = ?');
        $existingStmt->execute([$id]);
        $existing = $existingStmt->fetch();
        if (!$existing) {
            setFlash('danger', 'Study material not found.');
            redirect('materials.php');
        }

        $fileName = $existing['file_name'];
        $filePath = $existing['file_path'];
        $fileSize = (int)$existing['file_size'];

        if (isset($_FILES['pdf_file']) && ($_FILES['pdf_file']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
            $upload = handlePdfUpload($_FILES['pdf_file'], 'materials', $courseCode);
            if (!$upload['success']) {
                setFlash('danger', $upload['error']);
                redirect('materials.php');
            }
            deleteUploadedFile($existing['file_path']);
            $fileName = $upload['file_name'];
            $filePath = $upload['file_path'];
            $fileSize = $upload['file_size'];
        }

        $stmt = $pdo->prepare('
            UPDATE study_materials
            SET course_id = ?, semester_id = ?, subject_id = ?, title = ?, description = ?, material_type = ?,
                file_name = ?, file_path = ?, file_size = ?, status = ?
            WHERE id = ?
        ');
        $stmt->execute([
            $courseId,
            $semesterId,
            $subjectId,
            $title,
            $description,
            $materialType,
            $fileName,
            $filePath,
            $fileSize,
            $status,
            $id,
        ]);

        setFlash('success', "Study material '{$title}' updated successfully.");
        redirect('materials.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        $stmt = $pdo->prepare('SELECT file_path FROM study_materials WHERE id = ?');
        $stmt->execute([$id]);
        $row = $stmt->fetch();

        if ($row) {
            deleteUploadedFile($row['file_path']);
            $del = $pdo->prepare('DELETE FROM study_materials WHERE id = ?');
            $del->execute([$id]);
            setFlash('success', 'Study material and PDF file deleted successfully.');
        }
        redirect('materials.php');
    }
}

// Filters
$search = trim((string)($_GET['search'] ?? ''));
$courseFilter = (int)($_GET['course_id'] ?? 0);
$semesterFilter = (int)($_GET['semester_id'] ?? 0);
$subjectFilter = (int)($_GET['subject_id'] ?? 0);
$typeFilter = trim((string)($_GET['material_type'] ?? ''));
$statusFilter = trim((string)($_GET['status'] ?? ''));
$page = max(1, (int)($_GET['page'] ?? 1));

$filterSemesters = [];
if ($courseFilter > 0) {
    $sStmt = $pdo->prepare('SELECT id, semester_name FROM semesters WHERE course_id = ? ORDER BY semester_number ASC');
    $sStmt->execute([$courseFilter]);
    $filterSemesters = $sStmt->fetchAll();
}

$filterSubjects = [];
if ($courseFilter > 0 && $semesterFilter > 0) {
    $subStmt = $pdo->prepare('SELECT id, subject_code, subject_name FROM subjects WHERE course_id = ? AND semester_id = ? ORDER BY subject_code ASC');
    $subStmt->execute([$courseFilter, $semesterFilter]);
    $filterSubjects = $subStmt->fetchAll();
}

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(m.title LIKE ? OR m.description LIKE ? OR m.file_name LIKE ? OR sub.subject_name LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like, $like);
}
if ($courseFilter > 0) {
    $where[] = 'm.course_id = ?';
    $params[] = $courseFilter;
}
if ($semesterFilter > 0) {
    $where[] = 'm.semester_id = ?';
    $params[] = $semesterFilter;
}
if ($subjectFilter > 0) {
    $where[] = 'm.subject_id = ?';
    $params[] = $subjectFilter;
}
if (in_array($typeFilter, $materialTypes, true)) {
    $where[] = 'm.material_type = ?';
    $params[] = $typeFilter;
}
if (in_array($statusFilter, $statuses, true)) {
    $where[] = 'm.status = ?';
    $params[] = $statusFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM study_materials m JOIN subjects sub ON sub.id = m.subject_id {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT m.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name,
           COALESCE(a.full_name, 'System') AS uploader_name
    FROM study_materials m
    JOIN courses c ON c.id = m.course_id
    JOIN semesters s ON s.id = m.semester_id
    JOIN subjects sub ON sub.id = m.subject_id
    LEFT JOIN admins a ON a.id = m.uploaded_by
    {$whereSql}
    ORDER BY m.created_at DESC, m.id DESC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$materials = $stmt->fetchAll();

$pageTitle = 'Study Materials (PDF Upload)';
$pageSubtitle = 'Upload, organize, preview, and manage PDF notes, lab manuals, and syllabi';
$activePage = 'materials';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="materials.php" class="row g-2 align-items-end">
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Search</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Title, filename, subject...">
            </div>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Course</label>
            <select name="course_id" id="filterMatCourse" class="form-select form-select-sm"
                    data-course-select data-semester-target="#filterMatSemester" data-subject-target="#filterMatSubject"
                    data-semester-placeholder="All Semesters" data-subject-placeholder="All Subjects">
                <option value="">All Courses</option>
                <?php foreach ($allCourses as $c): ?>
                    <option value="<?= (int)$c['id'] ?>" <?= $courseFilter === (int)$c['id'] ? 'selected' : '' ?>><?= e($c['course_code']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Semester</label>
            <select name="semester_id" id="filterMatSemester" class="form-select form-select-sm"
                    data-semester-select data-course-source="#filterMatCourse" data-subject-target="#filterMatSubject"
                    data-subject-placeholder="All Subjects">
                <option value="">All Semesters</option>
                <?php foreach ($filterSemesters as $fs): ?>
                    <option value="<?= (int)$fs['id'] ?>" <?= $semesterFilter === (int)$fs['id'] ? 'selected' : '' ?>><?= e($fs['semester_name']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Subject</label>
            <select name="subject_id" id="filterMatSubject" class="form-select form-select-sm">
                <option value="">All Subjects</option>
                <?php foreach ($filterSubjects as $fsub): ?>
                    <option value="<?= (int)$fsub['id'] ?>" <?= $subjectFilter === (int)$fsub['id'] ? 'selected' : '' ?>><?= e($fsub['subject_code'] . ' - ' . $fsub['subject_name']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end flex-wrap">
            <select name="material_type" class="form-select form-select-sm w-auto">
                <option value="">All Types</option>
                <?php foreach ($materialTypes as $mt): ?>
                    <option value="<?= e($mt) ?>" <?= $typeFilter === $mt ? 'selected' : '' ?>><?= e($mt) ?></option>
                <?php endforeach; ?>
            </select>
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel"></i></button>
            <a href="materials.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#materialFormModal" onclick="openMaterialModal()">
                <i class="bi bi-cloud-upload me-1"></i>Upload PDF
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Study Materials <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> files)</span></span>
        <span class="small text-muted"><i class="bi bi-folder2-open me-1"></i>Stored in <code>uploads/materials/&lt;course&gt;/</code></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Title &amp; File</th>
                    <th>Course / Sem / Subject</th>
                    <th>Type</th>
                    <th>Size</th>
                    <th>Status</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$materials): ?>
                    <tr><td colspan="6" class="text-center text-muted py-5">No study materials found.</td></tr>
                <?php else: ?>
                    <?php foreach ($materials as $m): ?>
                        <tr>
                            <td>
                                <div class="d-flex align-items-center gap-2">
                                    <i class="bi bi-file-earmark-pdf-fill text-danger fs-4"></i>
                                    <div>
                                        <div class="fw-semibold text-dark"><?= e($m['title']) ?></div>
                                        <div class="small text-muted font-monospace"><?= e($m['file_path']) ?></div>
                                    </div>
                                </div>
                            </td>
                            <td class="small">
                                <span class="dm-code-pill"><?= e($m['course_code']) ?></span>
                                <span class="text-muted ms-1"><?= e($m['semester_name']) ?></span>
                                <div class="text-dark mt-1"><?= e($m['subject_code'] . ' - ' . $m['subject_name']) ?></div>
                            </td>
                            <td><span class="dm-badge <?= badgeClass($m['material_type']) ?>"><?= e($m['material_type']) ?></span></td>
                            <td class="small text-muted"><?= e(formatBytes((int)$m['file_size'])) ?></td>
                            <td><span class="dm-badge <?= badgeClass($m['status']) ?>"><?= e($m['status']) ?></span></td>
                            <td class="text-end text-nowrap">
                                <a href="view_pdf.php?type=material&id=<?= (int)$m['id'] ?>" target="_blank" class="btn btn-sm btn-dm-outline" title="Open PDF">
                                    <i class="bi bi-file-pdf text-danger"></i>
                                </a>
                                <a href="view_pdf.php?type=material&id=<?= (int)$m['id'] ?>&download=1" class="btn btn-sm btn-dm-outline" title="Download PDF">
                                    <i class="bi bi-download text-success"></i>
                                </a>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View Metadata"
                                        onclick='viewMaterial(<?= json_encode($m, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editMaterial(<?= json_encode($m, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$m['id'] ?>"
                                        data-label="<?= e($m['title']) ?>"
                                        data-url="materials.php">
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
        <div class="small text-muted">Showing <?= count($materials) ?> of <?= $pagination['total_rows'] ?> materials</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Material Modal -->
<div class="modal fade" id="materialFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="materialModalTitle">Upload Study Material PDF</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="materials.php" enctype="multipart/form-data">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="matAction" value="add">
                <input type="hidden" name="id" id="matId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Course *</label>
                            <select class="form-select" name="course_id" id="matCourseId"
                                    data-course-select data-semester-target="#matSemesterId" data-subject-target="#matSubjectId" required>
                                <option value="">-- Select Course --</option>
                                <?php foreach ($allCourses as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= e($c['course_code'] . ' - ' . $c['course_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Semester *</label>
                            <select class="form-select" name="semester_id" id="matSemesterId"
                                    data-semester-select data-course-source="#matCourseId" data-subject-target="#matSubjectId" required>
                                <option value="">-- Select Semester --</option>
                            </select>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Subject *</label>
                            <select class="form-select" name="subject_id" id="matSubjectId" required>
                                <option value="">-- Select Subject --</option>
                            </select>
                        </div>
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small">Material Title *</label>
                            <input type="text" class="form-control" name="title" id="matTitle" placeholder="e.g. Unit 1-3 Complete Lecture Notes" maxlength="200" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Material Type</label>
                            <select class="form-select" name="material_type" id="matType">
                                <?php foreach ($materialTypes as $mt): ?>
                                    <option value="<?= e($mt) ?>"><?= e($mt) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small" id="matPdfLabel">Select PDF File * (Max 25 MB)</label>
                            <input type="file" class="form-control" name="pdf_file" id="matPdfFile" accept="application/pdf,.pdf">
                            <div class="form-text small" id="matPdfHelp">Only verified PDF documents (.pdf) are accepted.</div>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Status</label>
                            <select class="form-select" name="status" id="matStatus">
                                <?php foreach ($statuses as $st): ?>
                                    <option value="<?= e($st) ?>"><?= e($st) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Description</label>
                            <textarea class="form-control" name="description" id="matDescription" rows="3" placeholder="Topics covered in this PDF..."></textarea>
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="matSubmitBtn">Upload Material</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Material Modal -->
<div class="modal fade" id="materialViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-file-earmark-pdf text-danger me-2"></i>Study Material Details</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="materialViewBody"></div>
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
function openMaterialModal() {
    document.getElementById('materialModalTitle').textContent = 'Upload Study Material PDF';
    document.getElementById('matAction').value = 'add';
    document.getElementById('matId').value = '';
    document.getElementById('matCourseId').value = '';
    document.getElementById('matSemesterId').innerHTML = '<option value="">-- Select Semester --</option>';
    document.getElementById('matSubjectId').innerHTML = '<option value="">-- Select Subject --</option>';
    document.getElementById('matTitle').value = '';
    document.getElementById('matType').value = 'Lecture Notes';
    document.getElementById('matStatus').value = 'Published';
    document.getElementById('matDescription').value = '';
    document.getElementById('matPdfFile').value = '';
    document.getElementById('matPdfFile').setAttribute('required', 'required');
    document.getElementById('matPdfLabel').textContent = 'Select PDF File * (Max 25 MB)';
    document.getElementById('matPdfHelp').textContent = 'Only verified PDF documents (.pdf) are accepted.';
    document.getElementById('matSubmitBtn').textContent = 'Upload Material';
}

async function editMaterial(m) {
    document.getElementById('materialModalTitle').textContent = 'Edit Study Material';
    document.getElementById('matAction').value = 'edit';
    document.getElementById('matId').value = m.id;
    document.getElementById('matCourseId').value = m.course_id;
    await window.loadSemestersForCourse(m.course_id, document.getElementById('matSemesterId'), m.semester_id);
    await window.loadSubjectsForSemester(m.course_id, m.semester_id, document.getElementById('matSubjectId'), m.subject_id);
    document.getElementById('matTitle').value = m.title;
    document.getElementById('matType').value = m.material_type;
    document.getElementById('matStatus').value = m.status;
    document.getElementById('matDescription').value = m.description || '';
    document.getElementById('matPdfFile').value = '';
    document.getElementById('matPdfFile').removeAttribute('required');
    document.getElementById('matPdfLabel').textContent = 'Replace PDF File (Optional)';
    document.getElementById('matPdfHelp').textContent = 'Current file: ' + m.file_name + ' (leave empty to keep existing file)';
    document.getElementById('matSubmitBtn').textContent = 'Update Material';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('materialFormModal')).show();
}

function viewMaterial(m) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    document.getElementById('materialViewBody').innerHTML = `
        <div class="d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
            <div>
                <span class="dm-code-pill">\${esc(m.course_code)}</span>
                <span class="dm-badge badge-dm-info ms-1">\${esc(m.semester_name)}</span>
                <span class="dm-badge badge-dm-teal ms-1">\${esc(m.subject_code)} - \${esc(m.subject_name)}</span>
            </div>
            <span class="dm-badge badge-dm-secondary">\${esc(m.material_type)}</span>
        </div>
        <h5 class="fw-bold mb-2">\${esc(m.title)}</h5>
        <p class="text-muted small mb-3">\${esc(m.description || 'No description provided.')}</p>
        <div class="p-3 bg-light rounded-3 small mb-3">
            <div><strong>Stored Path:</strong> <code>\${esc(m.file_path)}</code></div>
            <div><strong>Uploaded By:</strong> \${esc(m.uploader_name)} &bull; <strong>Created:</strong> \${esc(m.created_at)}</div>
        </div>
        <div class="ratio ratio-16x9 border rounded-3 overflow-hidden mb-3">
            <iframe src="view_pdf.php?type=material&id=\${encodeURIComponent(m.id)}" title="PDF Preview"></iframe>
        </div>
        <div class="d-flex gap-2">
            <a href="view_pdf.php?type=material&id=\${encodeURIComponent(m.id)}" target="_blank" class="btn btn-sm btn-dm-primary">
                <i class="bi bi-box-arrow-up-right me-1"></i>Open Fullscreen
            </a>
            <a href="view_pdf.php?type=material&id=\${encodeURIComponent(m.id)}&download=1" class="btn btn-sm btn-dm-outline">
                <i class="bi bi-download me-1"></i>Download PDF
            </a>
        </div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('materialViewModal')).show();
}

document.addEventListener('DOMContentLoaded', () => {
    if ({$autoOpenAdd}) {
        openMaterialModal();
        bootstrap.Modal.getOrCreateInstance(document.getElementById('materialFormModal')).show();
    }
});
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

