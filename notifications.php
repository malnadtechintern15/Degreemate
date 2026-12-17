<?php
/**
 * DegreeMate - Notifications Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allCourses = $pdo->query('SELECT id, course_code, course_name FROM courses ORDER BY course_code ASC')->fetchAll();
$types = ['General', 'Exam', 'Material', 'Quiz', 'Urgent'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('notifications.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id         = (int)($_POST['id'] ?? 0);
        $title      = trim((string)($_POST['title'] ?? ''));
        $message    = trim((string)($_POST['message'] ?? ''));
        $type       = in_array($_POST['notification_type'] ?? '', $types, true) ? $_POST['notification_type'] : 'General';
        $courseId   = (int)($_POST['target_course_id'] ?? 0);
        $semesterId = (int)($_POST['target_semester_id'] ?? 0);
        $isActive   = isset($_POST['is_active']) ? 1 : 0;

        if ($title === '' || $message === '') {
            setFlash('danger', 'Notification title and message are required.');
            redirect('notifications.php');
        }

        $targetCourse = $courseId > 0 ? $courseId : null;
        $targetSem = ($courseId > 0 && $semesterId > 0) ? $semesterId : null;

        if ($action === 'add') {
            $stmt = $pdo->prepare('
                INSERT INTO notifications (title, message, notification_type, target_course_id, target_semester_id, is_active, sent_by)
                VALUES (?, ?, ?, ?, ?, ?, ?)
            ');
            $stmt->execute([$title, $message, $type, $targetCourse, $targetSem, $isActive, $_SESSION['admin_id']]);
            setFlash('success', "Notification '{$title}' published.");
        } else {
            $stmt = $pdo->prepare('
                UPDATE notifications
                SET title = ?, message = ?, notification_type = ?, target_course_id = ?, target_semester_id = ?, is_active = ?
                WHERE id = ?
            ');
            $stmt->execute([$title, $message, $type, $targetCourse, $targetSem, $isActive, $id]);
            setFlash('success', "Notification '{$title}' updated.");
        }
        redirect('notifications.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            $pdo->prepare('DELETE FROM notifications WHERE id = ?')->execute([$id]);
            setFlash('success', 'Notification deleted successfully.');
        }
        redirect('notifications.php');
    }
}

// Filters
$search = trim((string)($_GET['search'] ?? ''));
$typeFilter = trim((string)($_GET['type'] ?? ''));
$courseFilter = (int)($_GET['course_id'] ?? 0);
$statusFilter = trim((string)($_GET['is_active'] ?? ''));
$page = max(1, (int)($_GET['page'] ?? 1));

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(n.title LIKE ? OR n.message LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like);
}
if (in_array($typeFilter, $types, true)) {
    $where[] = 'n.notification_type = ?';
    $params[] = $typeFilter;
}
if ($courseFilter > 0) {
    $where[] = 'n.target_course_id = ?';
    $params[] = $courseFilter;
}
if ($statusFilter === '1' || $statusFilter === '0') {
    $where[] = 'n.is_active = ?';
    $params[] = (int)$statusFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM notifications n {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT n.*, c.course_code, s.semester_name, COALESCE(a.full_name, 'Admin') AS sender_name
    FROM notifications n
    LEFT JOIN courses c ON c.id = n.target_course_id
    LEFT JOIN semesters s ON s.id = n.target_semester_id
    LEFT JOIN admins a ON a.id = n.sent_by
    {$whereSql}
    ORDER BY n.created_at DESC, n.id DESC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$notifications = $stmt->fetchAll();

$pageTitle = 'Notifications Management';
$pageSubtitle = 'Broadcast announcements, exam alerts, and study updates to students';
$activePage = 'notifications';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="notifications.php" class="row g-2 align-items-end">
        <div class="col-md-4">
            <label class="form-label small fw-semibold text-muted mb-1">Search</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Search title or message...">
            </div>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Type</label>
            <select name="type" class="form-select form-select-sm">
                <option value="">All Types</option>
                <?php foreach ($types as $t): ?>
                    <option value="<?= e($t) ?>" <?= $typeFilter === $t ? 'selected' : '' ?>><?= e($t) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Target Course</label>
            <select name="course_id" class="form-select form-select-sm">
                <option value="">All Courses</option>
                <?php foreach ($allCourses as $c): ?>
                    <option value="<?= (int)$c['id'] ?>" <?= $courseFilter === (int)$c['id'] ? 'selected' : '' ?>><?= e($c['course_code']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-1">
            <label class="form-label small fw-semibold text-muted mb-1">State</label>
            <select name="is_active" class="form-select form-select-sm">
                <option value="">All</option>
                <option value="1" <?= $statusFilter === '1' ? 'selected' : '' ?>>Active</option>
                <option value="0" <?= $statusFilter === '0' ? 'selected' : '' ?>>Hidden</option>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="notifications.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#notifFormModal" onclick="openNotifModal()">
                <i class="bi bi-megaphone me-1"></i>New Alert
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Notifications <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> total)</span></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Title &amp; Message</th>
                    <th>Type</th>
                    <th>Target Audience</th>
                    <th>Status</th>
                    <th>Date</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$notifications): ?>
                    <tr><td colspan="6" class="text-center text-muted py-5">No notifications found.</td></tr>
                <?php else: ?>
                    <?php foreach ($notifications as $n): ?>
                        <tr>
                            <td style="max-width: 360px;">
                                <div class="fw-semibold text-dark"><?= e($n['title']) ?></div>
                                <div class="small text-muted text-truncate"><?= e($n['message']) ?></div>
                            </td>
                            <td><span class="dm-badge <?= badgeClass($n['notification_type']) ?>"><?= e($n['notification_type']) ?></span></td>
                            <td class="small">
                                <?php if ($n['course_code']): ?>
                                    <span class="dm-code-pill"><?= e($n['course_code']) ?></span>
                                    <span class="text-muted ms-1"><?= e($n['semester_name'] ?: 'All Semesters') ?></span>
                                <?php else: ?>
                                    <span class="dm-badge badge-dm-secondary">All Students</span>
                                <?php endif; ?>
                            </td>
                            <td>
                                <span class="dm-badge <?= (int)$n['is_active'] === 1 ? 'badge-dm-success' : 'badge-dm-secondary' ?>">
                                    <?= (int)$n['is_active'] === 1 ? 'Active' : 'Hidden' ?>
                                </span>
                            </td>
                            <td class="small text-muted"><?= e(date('M d, Y', strtotime($n['created_at']))) ?></td>
                            <td class="text-end text-nowrap">
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View"
                                        onclick='viewNotif(<?= json_encode($n, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editNotif(<?= json_encode($n, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$n['id'] ?>"
                                        data-label="<?= e($n['title']) ?>"
                                        data-url="notifications.php">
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
        <div class="small text-muted">Showing <?= count($notifications) ?> of <?= $pagination['total_rows'] ?> notifications</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Notification Modal -->
<div class="modal fade" id="notifFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="notifModalTitle">Create Notification</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="notifications.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="notifAction" value="add">
                <input type="hidden" name="id" id="notifId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small">Notification Title *</label>
                            <input type="text" class="form-control" name="title" id="notifTitle" maxlength="200" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Type</label>
                            <select class="form-select" name="notification_type" id="notifType">
                                <?php foreach ($types as $t): ?>
                                    <option value="<?= e($t) ?>"><?= e($t) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Target Course</label>
                            <select class="form-select" name="target_course_id" id="notifCourseId"
                                    data-course-select data-semester-target="#notifSemesterId" data-semester-placeholder="All Semesters">
                                <option value="">All Courses (Global)</option>
                                <?php foreach ($allCourses as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= e($c['course_code'] . ' - ' . $c['course_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Target Semester</label>
                            <select class="form-select" name="target_semester_id" id="notifSemesterId">
                                <option value="">All Semesters</option>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Message *</label>
                            <textarea class="form-control" name="message" id="notifMessage" rows="4" required></textarea>
                        </div>
                        <div class="col-12">
                            <div class="form-check">
                                <input class="form-check-input" type="checkbox" name="is_active" id="notifActive" checked>
                                <label class="form-check-label small fw-semibold" for="notifActive">Active (Visible to students)</label>
                            </div>
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="notifSubmitBtn">Send Notification</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Notification Modal -->
<div class="modal fade" id="notifViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-bell text-primary me-2"></i>Notification Details</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="notifViewBody"></div>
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
function openNotifModal() {
    document.getElementById('notifModalTitle').textContent = 'Create Notification';
    document.getElementById('notifAction').value = 'add';
    document.getElementById('notifId').value = '';
    document.getElementById('notifTitle').value = '';
    document.getElementById('notifType').value = 'General';
    document.getElementById('notifCourseId').value = '';
    document.getElementById('notifSemesterId').innerHTML = '<option value="">All Semesters</option>';
    document.getElementById('notifMessage').value = '';
    document.getElementById('notifActive').checked = true;
    document.getElementById('notifSubmitBtn').textContent = 'Send Notification';
}

async function editNotif(n) {
    document.getElementById('notifModalTitle').textContent = 'Edit Notification';
    document.getElementById('notifAction').value = 'edit';
    document.getElementById('notifId').value = n.id;
    document.getElementById('notifTitle').value = n.title;
    document.getElementById('notifType').value = n.notification_type;
    document.getElementById('notifCourseId').value = n.target_course_id || '';
    if (n.target_course_id) {
        await window.loadSemestersForCourse(n.target_course_id, document.getElementById('notifSemesterId'), n.target_semester_id || '', 'All Semesters');
    } else {
        document.getElementById('notifSemesterId').innerHTML = '<option value="">All Semesters</option>';
    }
    document.getElementById('notifMessage').value = n.message;
    document.getElementById('notifActive').checked = Number(n.is_active) === 1;
    document.getElementById('notifSubmitBtn').textContent = 'Update Notification';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('notifFormModal')).show();
}

function viewNotif(n) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    document.getElementById('notifViewBody').innerHTML = `
        <div class="mb-2">
            <span class="dm-badge badge-dm-info">\${esc(n.notification_type)}</span>
            <span class="dm-badge badge-dm-secondary ms-1">\${n.course_code ? esc(n.course_code) + ' ' + esc(n.semester_name || '') : 'All Students'}</span>
        </div>
        <h5 class="fw-bold mb-2">\${esc(n.title)}</h5>
        <p class="text-dark mb-3" style="white-space: pre-line;">\${esc(n.message)}</p>
        <div class="small text-muted border-top pt-2">Sent by \${esc(n.sender_name)} on \${esc(n.created_at)}</div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('notifViewModal')).show();
}

document.addEventListener('DOMContentLoaded', () => {
    if ({$autoOpenAdd}) {
        openNotifModal();
        bootstrap.Modal.getOrCreateInstance(document.getElementById('notifFormModal')).show();
    }
});
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

