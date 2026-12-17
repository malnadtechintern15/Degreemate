<?php
/**
 * DegreeMate - Bookmarks Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allStudents = $pdo->query('SELECT id, full_name, roll_number FROM students ORDER BY full_name ASC')->fetchAll();
$itemTypes = [
    'material'       => 'Study Material',
    'question_paper' => 'Question Paper',
    'important_qa'   => 'Important Q&A',
    'quiz'           => 'Quiz',
];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('bookmarks.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id        = (int)($_POST['id'] ?? 0);
        $studentId = (int)($_POST['student_id'] ?? 0);
        $itemType  = array_key_exists($_POST['item_type'] ?? '', $itemTypes) ? $_POST['item_type'] : '';
        $itemId    = (int)($_POST['item_id'] ?? 0);
        $notes     = trim((string)($_POST['notes'] ?? ''));

        if ($studentId <= 0 || $itemType === '' || $itemId <= 0) {
            setFlash('danger', 'Student, Resource Type, and Resource Item are required.');
            redirect('bookmarks.php');
        }

        try {
            if ($action === 'add') {
                $stmt = $pdo->prepare('INSERT INTO bookmarks (student_id, item_type, item_id, notes) VALUES (?, ?, ?, ?)');
                $stmt->execute([$studentId, $itemType, $itemId, $notes]);
                setFlash('success', 'Bookmark added successfully.');
            } else {
                $stmt = $pdo->prepare('UPDATE bookmarks SET student_id = ?, item_type = ?, item_id = ?, notes = ? WHERE id = ?');
                $stmt->execute([$studentId, $itemType, $itemId, $notes, $id]);
                setFlash('success', 'Bookmark updated successfully.');
            }
        } catch (PDOException $e) {
            if ($e->getCode() === '23000') {
                setFlash('warning', 'This student has already bookmarked the selected item.');
            } else {
                setFlash('danger', 'Database error while saving bookmark.');
            }
        }
        redirect('bookmarks.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            $pdo->prepare('DELETE FROM bookmarks WHERE id = ?')->execute([$id]);
            setFlash('success', 'Bookmark deleted successfully.');
        }
        redirect('bookmarks.php');
    }
}

// Filters
$search = trim((string)($_GET['search'] ?? ''));
$studentFilter = (int)($_GET['student_id'] ?? 0);
$typeFilter = trim((string)($_GET['item_type'] ?? ''));
$page = max(1, (int)($_GET['page'] ?? 1));

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(st.full_name LIKE ? OR st.roll_number LIKE ? OR b.notes LIKE ? OR m.title LIKE ? OR qp.title LIKE ? OR qa.question LIKE ? OR qz.title LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like, $like, $like, $like, $like);
}
if ($studentFilter > 0) {
    $where[] = 'b.student_id = ?';
    $params[] = $studentFilter;
}
if (array_key_exists($typeFilter, $itemTypes)) {
    $where[] = 'b.item_type = ?';
    $params[] = $typeFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$baseJoins = "
    FROM bookmarks b
    JOIN students st ON st.id = b.student_id
    JOIN courses c ON c.id = st.course_id
    LEFT JOIN study_materials m ON b.item_type = 'material' AND m.id = b.item_id
    LEFT JOIN question_papers qp ON b.item_type = 'question_paper' AND qp.id = b.item_id
    LEFT JOIN important_qa qa ON b.item_type = 'important_qa' AND qa.id = b.item_id
    LEFT JOIN quizzes qz ON b.item_type = 'quiz' AND qz.id = b.item_id
";

$countStmt = $pdo->prepare("SELECT COUNT(*) {$baseJoins} {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT b.*, st.full_name AS student_name, st.roll_number, c.course_code,
           COALESCE(m.title, qp.title, qa.question, qz.title, CONCAT('Deleted Item #', b.item_id)) AS resolved_title
    {$baseJoins}
    {$whereSql}
    ORDER BY b.created_at DESC, b.id DESC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$bookmarks = $stmt->fetchAll();

$pageTitle = 'Bookmarks Management';
$pageSubtitle = 'View and manage resources bookmarked by students for quick revision';
$activePage = 'bookmarks';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="bookmarks.php" class="row g-2 align-items-end">
        <div class="col-md-4">
            <label class="form-label small fw-semibold text-muted mb-1">Search</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Student, resource title, or note...">
            </div>
        </div>
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Student</label>
            <select name="student_id" class="form-select form-select-sm">
                <option value="">All Students</option>
                <?php foreach ($allStudents as $st): ?>
                    <option value="<?= (int)$st['id'] ?>" <?= $studentFilter === (int)$st['id'] ? 'selected' : '' ?>>
                        <?= e($st['full_name'] . ' (' . $st['roll_number'] . ')') ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Resource Type</label>
            <select name="item_type" class="form-select form-select-sm">
                <option value="">All Types</option>
                <?php foreach ($itemTypes as $k => $label): ?>
                    <option value="<?= e($k) ?>" <?= $typeFilter === $k ? 'selected' : '' ?>><?= e($label) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="bookmarks.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#bookmarkFormModal" onclick="openBookmarkModal()">
                <i class="bi bi-plus-lg me-1"></i>Add
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Student Bookmarks <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> total)</span></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Student</th>
                    <th>Type</th>
                    <th>Bookmarked Resource</th>
                    <th>Student Note</th>
                    <th>Saved On</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$bookmarks): ?>
                    <tr><td colspan="6" class="text-center text-muted py-5">No bookmarks found.</td></tr>
                <?php else: ?>
                    <?php foreach ($bookmarks as $b): ?>
                        <tr>
                            <td>
                                <div class="fw-semibold text-dark"><?= e($b['student_name']) ?></div>
                                <div class="small text-muted"><span class="dm-code-pill"><?= e($b['roll_number']) ?></span> &bull; <?= e($b['course_code']) ?></div>
                            </td>
                            <td><span class="dm-badge badge-dm-teal"><?= e($itemTypes[$b['item_type']] ?? $b['item_type']) ?></span></td>
                            <td style="max-width: 320px;" class="fw-medium text-dark"><?= e($b['resolved_title']) ?></td>
                            <td class="small text-muted"><?= e($b['notes'] ?: '—') ?></td>
                            <td class="small text-muted"><?= e(date('M d, Y', strtotime($b['created_at']))) ?></td>
                            <td class="text-end text-nowrap">
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View"
                                        onclick='viewBookmark(<?= json_encode($b, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editBookmark(<?= json_encode($b, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$b['id'] ?>"
                                        data-label="<?= e($b['student_name'] . ' - ' . mb_substr($b['resolved_title'], 0, 40)) ?>"
                                        data-url="bookmarks.php">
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
        <div class="small text-muted">Showing <?= count($bookmarks) ?> of <?= $pagination['total_rows'] ?> bookmarks</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Bookmark Modal -->
<div class="modal fade" id="bookmarkFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="bmModalTitle">Add Bookmark</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="bookmarks.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="bmAction" value="add">
                <input type="hidden" name="id" id="bmId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Student *</label>
                            <select class="form-select" name="student_id" id="bmStudentId" required>
                                <option value="">-- Select Student --</option>
                                <?php foreach ($allStudents as $st): ?>
                                    <option value="<?= (int)$st['id'] ?>"><?= e($st['full_name'] . ' (' . $st['roll_number'] . ')') ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Resource Type *</label>
                            <select class="form-select" name="item_type" id="bmItemType" required>
                                <option value="">-- Select Type --</option>
                                <?php foreach ($itemTypes as $k => $label): ?>
                                    <option value="<?= e($k) ?>"><?= e($label) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Resource Item *</label>
                            <select class="form-select" name="item_id" id="bmItemId" required>
                                <option value="">-- Select Item --</option>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Revision Note</label>
                            <input type="text" class="form-control" name="notes" id="bmNotes" maxlength="255" placeholder="Optional note...">
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="bmSubmitBtn">Save Bookmark</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Bookmark Modal -->
<div class="modal fade" id="bookmarkViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-bookmark-star text-success me-2"></i>Bookmark Details</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="bmViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$extraScripts = <<<'HTML'
<script>
document.getElementById('bmItemType')?.addEventListener('change', async function () {
    await window.loadBookmarkItems(this.value, document.getElementById('bmItemId'));
});

function openBookmarkModal() {
    document.getElementById('bmModalTitle').textContent = 'Add Bookmark';
    document.getElementById('bmAction').value = 'add';
    document.getElementById('bmId').value = '';
    document.getElementById('bmStudentId').value = '';
    document.getElementById('bmItemType').value = '';
    document.getElementById('bmItemId').innerHTML = '<option value="">-- Select Item --</option>';
    document.getElementById('bmNotes').value = '';
    document.getElementById('bmSubmitBtn').textContent = 'Save Bookmark';
}

async function editBookmark(b) {
    document.getElementById('bmModalTitle').textContent = 'Edit Bookmark';
    document.getElementById('bmAction').value = 'edit';
    document.getElementById('bmId').value = b.id;
    document.getElementById('bmStudentId').value = b.student_id;
    document.getElementById('bmItemType').value = b.item_type;
    await window.loadBookmarkItems(b.item_type, document.getElementById('bmItemId'), b.item_id);
    document.getElementById('bmNotes').value = b.notes || '';
    document.getElementById('bmSubmitBtn').textContent = 'Update Bookmark';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('bookmarkFormModal')).show();
}

function viewBookmark(b) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    document.getElementById('bmViewBody').innerHTML = `
        <div class="mb-2">
            <span class="dm-code-pill">${esc(b.roll_number)}</span>
            <span class="fw-semibold ms-1">${esc(b.student_name)}</span>
        </div>
        <div class="p-3 bg-light rounded-3 mb-2">
            <div class="small text-muted text-uppercase fw-bold mb-1">${esc(b.item_type)}</div>
            <div class="fw-bold text-dark">${esc(b.resolved_title)}</div>
        </div>
        <div class="small"><strong>Note:</strong> ${esc(b.notes || 'No notes added.')}</div>
        <div class="small text-muted mt-2">Saved at: ${esc(b.created_at)}</div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('bookmarkViewModal')).show();
}
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

