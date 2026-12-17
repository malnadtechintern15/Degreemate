<?php
/**
 * DegreeMate - Quiz MCQs & Answer Keys Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allQuizzes = $pdo->query('
    SELECT q.id, q.title, c.course_code, sub.subject_code
    FROM quizzes q
    JOIN courses c ON c.id = q.course_id
    JOIN subjects sub ON sub.id = q.subject_id
    ORDER BY q.id DESC
')->fetchAll();

$quizFilter = (int)($_GET['quiz_id'] ?? 0);

/**
 * Helper to recalculate quiz total_marks from its MCQs when questions exist.
 */
function syncQuizTotalMarks(PDO $pdo, int $quizId): void
{
    $stmt = $pdo->prepare('SELECT COALESCE(SUM(marks), 0) AS total_m, COUNT(*) AS cnt FROM quiz_questions WHERE quiz_id = ?');
    $stmt->execute([$quizId]);
    $row = $stmt->fetch();
    if ($row && (int)$row['cnt'] > 0) {
        $upd = $pdo->prepare('UPDATE quizzes SET total_marks = ?, passing_marks = LEAST(passing_marks, ?) WHERE id = ?');
        $total = (int)$row['total_m'];
        $upd->execute([$total, $total, $quizId]);
    }
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $redirectQuiz = (int)($_POST['redirect_quiz_id'] ?? $quizFilter);
    $redirectUrl = $redirectQuiz > 0 ? "quiz_questions.php?quiz_id={$redirectQuiz}" : 'quiz_questions.php';
    requireValidCsrf($redirectUrl);
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id            = (int)($_POST['id'] ?? 0);
        $quizId        = (int)($_POST['quiz_id'] ?? 0);
        $questionText  = trim((string)($_POST['question_text'] ?? ''));
        $optionA       = trim((string)($_POST['option_a'] ?? ''));
        $optionB       = trim((string)($_POST['option_b'] ?? ''));
        $optionC       = trim((string)($_POST['option_c'] ?? ''));
        $optionD       = trim((string)($_POST['option_d'] ?? ''));
        $correctOption = in_array($_POST['correct_option'] ?? '', ['A', 'B', 'C', 'D'], true) ? $_POST['correct_option'] : 'A';
        $explanation   = trim((string)($_POST['explanation'] ?? ''));
        $marks         = max(1, min(20, (int)($_POST['marks'] ?? 1)));
        $order         = max(1, min(999, (int)($_POST['question_order'] ?? 1)));

        if ($quizId <= 0 || $questionText === '' || $optionA === '' || $optionB === '' || $optionC === '' || $optionD === '') {
            setFlash('danger', 'Quiz, Question text, and all four options (A, B, C, D) are required.');
            redirect($redirectUrl);
        }

        if ($action === 'add') {
            $stmt = $pdo->prepare('
                INSERT INTO quiz_questions
                (quiz_id, question_text, option_a, option_b, option_c, option_d, correct_option, explanation, marks, question_order)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ');
            $stmt->execute([$quizId, $questionText, $optionA, $optionB, $optionC, $optionD, $correctOption, $explanation, $marks, $order]);
            syncQuizTotalMarks($pdo, $quizId);
            setFlash('success', 'MCQ and Answer Key added successfully.');
        } else {
            $stmt = $pdo->prepare('
                UPDATE quiz_questions
                SET quiz_id = ?, question_text = ?, option_a = ?, option_b = ?, option_c = ?, option_d = ?,
                    correct_option = ?, explanation = ?, marks = ?, question_order = ?
                WHERE id = ?
            ');
            $stmt->execute([$quizId, $questionText, $optionA, $optionB, $optionC, $optionD, $correctOption, $explanation, $marks, $order, $id]);
            syncQuizTotalMarks($pdo, $quizId);
            setFlash('success', 'MCQ and Answer Key updated successfully.');
        }
        redirect($quizId > 0 ? "quiz_questions.php?quiz_id={$quizId}" : $redirectUrl);
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            $qRow = $pdo->prepare('SELECT quiz_id FROM quiz_questions WHERE id = ?');
            $qRow->execute([$id]);
            $found = $qRow->fetch();
            $pdo->prepare('DELETE FROM quiz_questions WHERE id = ?')->execute([$id]);
            if ($found) {
                syncQuizTotalMarks($pdo, (int)$found['quiz_id']);
            }
            setFlash('success', 'MCQ deleted successfully.');
        }
        redirect($redirectUrl);
    }
}

// Filters
$search = trim((string)($_GET['search'] ?? ''));
$correctFilter = trim((string)($_GET['correct_option'] ?? ''));
$page = max(1, (int)($_GET['page'] ?? 1));

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(qq.question_text LIKE ? OR qq.option_a LIKE ? OR qq.option_b LIKE ? OR qq.option_c LIKE ? OR qq.option_d LIKE ? OR qq.explanation LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like, $like, $like, $like);
}
if ($quizFilter > 0) {
    $where[] = 'qq.quiz_id = ?';
    $params[] = $quizFilter;
}
if (in_array($correctFilter, ['A', 'B', 'C', 'D'], true)) {
    $where[] = 'qq.correct_option = ?';
    $params[] = $correctFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$countStmt = $pdo->prepare("SELECT COUNT(*) FROM quiz_questions qq {$whereSql}");
$countStmt->execute($params);
$pagination = buildPagination((int)$countStmt->fetchColumn(), $page);

$sql = "
    SELECT qq.*, q.title AS quiz_title, c.course_code, sub.subject_code
    FROM quiz_questions qq
    JOIN quizzes q ON q.id = qq.quiz_id
    JOIN courses c ON c.id = q.course_id
    JOIN subjects sub ON sub.id = q.subject_id
    {$whereSql}
    ORDER BY qq.quiz_id DESC, qq.question_order ASC, qq.id ASC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$questions = $stmt->fetchAll();

$pageTitle = 'MCQs & Answer Keys';
$pageSubtitle = 'Build multiple-choice questions, define correct answer keys, and add explanations';
$activePage = 'quiz_questions';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="dm-filter-bar">
    <form method="GET" action="quiz_questions.php" class="row g-2 align-items-end">
        <div class="col-md-4">
            <label class="form-label small fw-semibold text-muted mb-1">Search MCQs</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Search question, options, or explanation...">
            </div>
        </div>
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Filter by Quiz</label>
            <select name="quiz_id" class="form-select form-select-sm">
                <option value="">All Quizzes</option>
                <?php foreach ($allQuizzes as $qz): ?>
                    <option value="<?= (int)$qz['id'] ?>" <?= $quizFilter === (int)$qz['id'] ? 'selected' : '' ?>>
                        [<?= e($qz['course_code']) ?>] <?= e($qz['title']) ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Answer Key</label>
            <select name="correct_option" class="form-select form-select-sm">
                <option value="">All Keys</option>
                <?php foreach (['A', 'B', 'C', 'D'] as $opt): ?>
                    <option value="<?= $opt ?>" <?= $correctFilter === $opt ? 'selected' : '' ?>>Option <?= $opt ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="quiz_questions.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#mcqFormModal" onclick="openMcqModal()">
                <i class="bi bi-plus-lg me-1"></i>Add MCQ
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center flex-wrap gap-2">
        <span class="fw-semibold text-dark">MCQ Question Bank &amp; Answer Keys <span class="text-muted fw-normal small">(<?= $pagination['total_rows'] ?> questions)</span></span>
        <a href="quizzes.php" class="btn btn-sm btn-dm-outline"><i class="bi bi-arrow-left me-1"></i>Back to Quizzes</a>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>#</th>
                    <th>Quiz</th>
                    <th>Question &amp; Options</th>
                    <th>Answer Key</th>
                    <th>Marks</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$questions): ?>
                    <tr><td colspan="6" class="text-center text-muted py-5">No MCQs found.</td></tr>
                <?php else: ?>
                    <?php foreach ($questions as $qq): ?>
                        <?php
                        $keyCol = 'option_' . strtolower($qq['correct_option']);
                        $correctText = $qq[$keyCol] ?? '';
                        ?>
                        <tr>
                            <td class="text-muted small">#<?= (int)$qq['question_order'] ?></td>
                            <td class="small">
                                <span class="dm-code-pill"><?= e($qq['course_code']) ?></span>
                                <div class="fw-semibold text-dark mt-1"><?= e($qq['quiz_title']) ?></div>
                            </td>
                            <td style="max-width: 380px;">
                                <div class="fw-semibold text-dark mb-1"><?= e($qq['question_text']) ?></div>
                                <div class="small text-muted">
                                    A: <?= e($qq['option_a']) ?> &bull;
                                    B: <?= e($qq['option_b']) ?> &bull;
                                    C: <?= e($qq['option_c']) ?> &bull;
                                    D: <?= e($qq['option_d']) ?>
                                </div>
                            </td>
                            <td>
                                <span class="dm-badge badge-dm-success">Option <?= e($qq['correct_option']) ?></span>
                                <div class="small text-muted mt-1"><?= e(mb_substr($correctText, 0, 45)) ?></div>
                            </td>
                            <td class="fw-semibold small"><?= (int)$qq['marks'] ?></td>
                            <td class="text-end text-nowrap">
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View Answer Key"
                                        onclick='viewMcq(<?= json_encode($qq, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editMcq(<?= json_encode($qq, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$qq['id'] ?>"
                                        data-label="<?= e(mb_substr($qq['question_text'], 0, 50)) ?>"
                                        data-url="quiz_questions.php<?= $quizFilter > 0 ? '?quiz_id=' . $quizFilter : '' ?>">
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
        <div class="small text-muted">Showing <?= count($questions) ?> of <?= $pagination['total_rows'] ?> questions</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit MCQ Modal -->
<div class="modal fade" id="mcqFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="mcqModalTitle">Add MCQ &amp; Answer Key</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="quiz_questions.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="mcqAction" value="add">
                <input type="hidden" name="id" id="mcqId" value="">
                <input type="hidden" name="redirect_quiz_id" value="<?= $quizFilter ?>">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small">Quiz *</label>
                            <select class="form-select" name="quiz_id" id="mcqQuizId" required>
                                <option value="">-- Select Quiz --</option>
                                <?php foreach ($allQuizzes as $qz): ?>
                                    <option value="<?= (int)$qz['id'] ?>" <?= $quizFilter === (int)$qz['id'] ? 'selected' : '' ?>>
                                        [<?= e($qz['course_code']) ?> - <?= e($qz['subject_code']) ?>] <?= e($qz['title']) ?>
                                    </option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-2">
                            <label class="form-label fw-semibold small">Marks</label>
                            <input type="number" class="form-control" name="marks" id="mcqMarks" min="1" max="20" value="1">
                        </div>
                        <div class="col-md-2">
                            <label class="form-label fw-semibold small">Order</label>
                            <input type="number" class="form-control" name="question_order" id="mcqOrder" min="1" max="999" value="1">
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Question Text *</label>
                            <textarea class="form-control" name="question_text" id="mcqQuestion" rows="2" required></textarea>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Option A *</label>
                            <input type="text" class="form-control" name="option_a" id="mcqOptA" maxlength="500" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Option B *</label>
                            <input type="text" class="form-control" name="option_b" id="mcqOptB" maxlength="500" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Option C *</label>
                            <input type="text" class="form-control" name="option_c" id="mcqOptC" maxlength="500" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Option D *</label>
                            <input type="text" class="form-control" name="option_d" id="mcqOptD" maxlength="500" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small text-success">Correct Answer Key *</label>
                            <select class="form-select border-success" name="correct_option" id="mcqCorrect" required>
                                <option value="A">Option A</option>
                                <option value="B">Option B</option>
                                <option value="C">Option C</option>
                                <option value="D">Option D</option>
                            </select>
                        </div>
                        <div class="col-md-8">
                            <label class="form-label fw-semibold small">Answer Key Explanation</label>
                            <input type="text" class="form-control" name="explanation" id="mcqExplanation" placeholder="Why this option is correct...">
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="mcqSubmitBtn">Save MCQ</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View MCQ Modal -->
<div class="modal fade" id="mcqViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-check2-square text-success me-2"></i>MCQ &amp; Answer Key</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="mcqViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$defaultQuizJs = $quizFilter > 0 ? (string)$quizFilter : '';
$extraScripts = <<<HTML
<script>
function openMcqModal() {
    document.getElementById('mcqModalTitle').textContent = 'Add MCQ & Answer Key';
    document.getElementById('mcqAction').value = 'add';
    document.getElementById('mcqId').value = '';
    document.getElementById('mcqQuizId').value = '{$defaultQuizJs}';
    document.getElementById('mcqMarks').value = '1';
    document.getElementById('mcqOrder').value = '1';
    document.getElementById('mcqQuestion').value = '';
    document.getElementById('mcqOptA').value = '';
    document.getElementById('mcqOptB').value = '';
    document.getElementById('mcqOptC').value = '';
    document.getElementById('mcqOptD').value = '';
    document.getElementById('mcqCorrect').value = 'A';
    document.getElementById('mcqExplanation').value = '';
    document.getElementById('mcqSubmitBtn').textContent = 'Save MCQ';
}

function editMcq(m) {
    document.getElementById('mcqModalTitle').textContent = 'Edit MCQ & Answer Key';
    document.getElementById('mcqAction').value = 'edit';
    document.getElementById('mcqId').value = m.id;
    document.getElementById('mcqQuizId').value = m.quiz_id;
    document.getElementById('mcqMarks').value = m.marks;
    document.getElementById('mcqOrder').value = m.question_order;
    document.getElementById('mcqQuestion').value = m.question_text;
    document.getElementById('mcqOptA').value = m.option_a;
    document.getElementById('mcqOptB').value = m.option_b;
    document.getElementById('mcqOptC').value = m.option_c;
    document.getElementById('mcqOptD').value = m.option_d;
    document.getElementById('mcqCorrect').value = m.correct_option;
    document.getElementById('mcqExplanation').value = m.explanation || '';
    document.getElementById('mcqSubmitBtn').textContent = 'Update MCQ';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('mcqFormModal')).show();
}

function viewMcq(m) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    const opts = [
        ['A', m.option_a],
        ['B', m.option_b],
        ['C', m.option_c],
        ['D', m.option_d],
    ].map(([k, v]) => `
        <div class="dm-option-item \${m.correct_option === k ? 'is-correct' : ''} small">
            <strong>\${k}.</strong> \${esc(v)}
            \${m.correct_option === k ? '<span class="badge bg-success float-end">Correct Key</span>' : ''}
        </div>
    `).join('');

    document.getElementById('mcqViewBody').innerHTML = `
        <div class="small text-muted mb-2">\${esc(m.course_code)} &bull; \${esc(m.quiz_title)}</div>
        <h6 class="fw-bold mb-3">Q\${esc(m.question_order)}. \${esc(m.question_text)}</h6>
        \${opts}
        <div class="p-3 bg-light rounded-3 small mt-3">
            <strong>Explanation:</strong> \${esc(m.explanation || 'No explanation provided.')}
        </div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('mcqViewModal')).show();
}
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

