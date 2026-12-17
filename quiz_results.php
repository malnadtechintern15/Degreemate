<?php
/**
 * DegreeMate - Quiz Results Management
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$allStudents = $pdo->query('SELECT id, full_name, roll_number FROM students ORDER BY full_name ASC')->fetchAll();
$allQuizzes = $pdo->query('
    SELECT q.id, q.title, q.total_marks, q.passing_marks, c.course_code,
           (SELECT COUNT(*) FROM quiz_questions qq WHERE qq.quiz_id = q.id) AS mcq_count
    FROM quizzes q
    JOIN courses c ON c.id = q.course_id
    ORDER BY q.id DESC
')->fetchAll();
$allCourses = $pdo->query('SELECT id, course_code FROM courses ORDER BY course_code ASC')->fetchAll();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('quiz_results.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'add' || $action === 'edit') {
        $id             = (int)($_POST['id'] ?? 0);
        $studentId      = (int)($_POST['student_id'] ?? 0);
        $quizId         = (int)($_POST['quiz_id'] ?? 0);
        $totalQuestions = max(1, (int)($_POST['total_questions'] ?? 1));
        $correctAnswers = max(0, min($totalQuestions, (int)($_POST['correct_answers'] ?? 0)));
        $wrongAnswers   = $totalQuestions - $correctAnswers;
        $score          = (float)($_POST['score'] ?? $correctAnswers);
        $totalMarks     = max(1.0, (float)($_POST['total_marks'] ?? $totalQuestions));
        $score          = max(0.0, min($totalMarks, $score));
        $percentage     = round(($score / $totalMarks) * 100, 2);
        $timeTaken      = max(0, (int)($_POST['time_taken_seconds'] ?? 0));

        // Determine pass/fail against quiz passing_marks
        $qStmt = $pdo->prepare('SELECT passing_marks FROM quizzes WHERE id = ?');
        $qStmt->execute([$quizId]);
        $qRow = $qStmt->fetch();
        if (!$qRow || $studentId <= 0) {
            setFlash('danger', 'Please select a valid Student and Quiz.');
            redirect('quiz_results.php');
        }
        $passingMarks = (float)$qRow['passing_marks'];
        $status = $score >= $passingMarks ? 'Passed' : 'Failed';

        if ($action === 'add') {
            $stmt = $pdo->prepare('
                INSERT INTO quiz_results
                (student_id, quiz_id, total_questions, correct_answers, wrong_answers, score, total_marks, percentage, time_taken_seconds, status, attempted_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())
            ');
            $stmt->execute([$studentId, $quizId, $totalQuestions, $correctAnswers, $wrongAnswers, $score, $totalMarks, $percentage, $timeTaken, $status]);
            setFlash('success', 'Quiz result recorded successfully.');
        } else {
            $stmt = $pdo->prepare('
                UPDATE quiz_results
                SET student_id = ?, quiz_id = ?, total_questions = ?, correct_answers = ?, wrong_answers = ?,
                    score = ?, total_marks = ?, percentage = ?, time_taken_seconds = ?, status = ?
                WHERE id = ?
            ');
            $stmt->execute([$studentId, $quizId, $totalQuestions, $correctAnswers, $wrongAnswers, $score, $totalMarks, $percentage, $timeTaken, $status, $id]);
            setFlash('success', 'Quiz result updated successfully.');
        }
        redirect('quiz_results.php');
    }

    if ($action === 'delete') {
        $id = (int)($_POST['id'] ?? 0);
        if ($id > 0) {
            $pdo->prepare('DELETE FROM quiz_results WHERE id = ?')->execute([$id]);
            setFlash('success', 'Quiz result deleted successfully.');
        }
        redirect('quiz_results.php');
    }
}

// Filters
$search = trim((string)($_GET['search'] ?? ''));
$quizFilter = (int)($_GET['quiz_id'] ?? 0);
$courseFilter = (int)($_GET['course_id'] ?? 0);
$statusFilter = trim((string)($_GET['status'] ?? ''));
$page = max(1, (int)($_GET['page'] ?? 1));

$where = [];
$params = [];

if ($search !== '') {
    $where[] = '(st.full_name LIKE ? OR st.roll_number LIKE ? OR q.title LIKE ?)';
    $like = '%' . $search . '%';
    array_push($params, $like, $like, $like);
}
if ($quizFilter > 0) {
    $where[] = 'qr.quiz_id = ?';
    $params[] = $quizFilter;
}
if ($courseFilter > 0) {
    $where[] = 'q.course_id = ?';
    $params[] = $courseFilter;
}
if (in_array($statusFilter, ['Passed', 'Failed'], true)) {
    $where[] = 'qr.status = ?';
    $params[] = $statusFilter;
}

$whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

$summaryStmt = $pdo->prepare("
    SELECT COUNT(*) AS total_cnt,
           COALESCE(ROUND(AVG(qr.percentage), 1), 0) AS avg_pct,
           SUM(CASE WHEN qr.status = 'Passed' THEN 1 ELSE 0 END) AS pass_cnt
    FROM quiz_results qr
    JOIN students st ON st.id = qr.student_id
    JOIN quizzes q ON q.id = qr.quiz_id
    {$whereSql}
");
$summaryStmt->execute($params);
$summary = $summaryStmt->fetch();
$totalRows = (int)($summary['total_cnt'] ?? 0);
$passRate = $totalRows > 0 ? round(((int)$summary['pass_cnt'] / $totalRows) * 100, 1) : 0;

$pagination = buildPagination($totalRows, $page);

$sql = "
    SELECT qr.*, st.full_name AS student_name, st.roll_number, st.email,
           q.title AS quiz_title, c.course_code, sub.subject_code
    FROM quiz_results qr
    JOIN students st ON st.id = qr.student_id
    JOIN quizzes q ON q.id = qr.quiz_id
    JOIN courses c ON c.id = q.course_id
    JOIN subjects sub ON sub.id = q.subject_id
    {$whereSql}
    ORDER BY qr.attempted_at DESC, qr.id DESC
    LIMIT {$pagination['per_page']} OFFSET {$pagination['offset']}
";
$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$results = $stmt->fetchAll();

$pageTitle = 'Quiz Results';
$pageSubtitle = 'Analyze student quiz attempts, scores, completion times, and pass rates';
$activePage = 'quiz_results';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<!-- Summary Mini Cards -->
<div class="row g-3 mb-3">
    <div class="col-md-4">
        <div class="dm-stat-card py-3">
            <div class="small text-muted">Filtered Attempts</div>
            <div class="fs-4 fw-bold text-dark"><?= $totalRows ?></div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="dm-stat-card py-3">
            <div class="small text-muted">Average Score</div>
            <div class="fs-4 fw-bold text-primary"><?= e($summary['avg_pct']) ?>%</div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="dm-stat-card py-3">
            <div class="small text-muted">Pass Rate</div>
            <div class="fs-4 fw-bold text-success"><?= e($passRate) ?>%</div>
        </div>
    </div>
</div>

<div class="dm-filter-bar">
    <form method="GET" action="quiz_results.php" class="row g-2 align-items-end">
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Search</label>
            <div class="input-group input-group-sm">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="search" class="form-control" value="<?= e($search) ?>" placeholder="Student, roll no, quiz...">
            </div>
        </div>
        <div class="col-md-2">
            <label class="form-label small fw-semibold text-muted mb-1">Course</label>
            <select name="course_id" class="form-select form-select-sm">
                <option value="">All Courses</option>
                <?php foreach ($allCourses as $c): ?>
                    <option value="<?= (int)$c['id'] ?>" <?= $courseFilter === (int)$c['id'] ? 'selected' : '' ?>><?= e($c['course_code']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-3">
            <label class="form-label small fw-semibold text-muted mb-1">Quiz</label>
            <select name="quiz_id" class="form-select form-select-sm">
                <option value="">All Quizzes</option>
                <?php foreach ($allQuizzes as $qz): ?>
                    <option value="<?= (int)$qz['id'] ?>" <?= $quizFilter === (int)$qz['id'] ? 'selected' : '' ?>><?= e($qz['title']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="col-md-1">
            <label class="form-label small fw-semibold text-muted mb-1">Result</label>
            <select name="status" class="form-select form-select-sm">
                <option value="">All</option>
                <option value="Passed" <?= $statusFilter === 'Passed' ? 'selected' : '' ?>>Passed</option>
                <option value="Failed" <?= $statusFilter === 'Failed' ? 'selected' : '' ?>>Failed</option>
            </select>
        </div>
        <div class="col-md-3 d-flex gap-2 justify-content-md-end">
            <button type="submit" class="btn btn-sm btn-dm-primary"><i class="bi bi-funnel me-1"></i>Filter</button>
            <a href="quiz_results.php" class="btn btn-sm btn-dm-outline">Reset</a>
            <button type="button" class="btn btn-sm btn-dm-primary" data-bs-toggle="modal" data-bs-target="#resultFormModal" onclick="openResultModal()">
                <i class="bi bi-plus-lg me-1"></i>Add Result
            </button>
        </div>
    </form>
</div>

<div class="dm-card overflow-hidden">
    <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center">
        <span class="fw-semibold text-dark">Student Quiz Scorecards <span class="text-muted fw-normal small">(<?= $totalRows ?> records)</span></span>
    </div>
    <div class="table-responsive">
        <table class="table table-dm align-middle">
            <thead>
                <tr>
                    <th>Student</th>
                    <th>Quiz &amp; Subject</th>
                    <th>Correct / Wrong</th>
                    <th>Score</th>
                    <th>Time Taken</th>
                    <th>Outcome</th>
                    <th class="text-end">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (!$results): ?>
                    <tr><td colspan="7" class="text-center text-muted py-5">No quiz results found.</td></tr>
                <?php else: ?>
                    <?php foreach ($results as $r): ?>
                        <tr>
                            <td>
                                <div class="fw-semibold text-dark"><?= e($r['student_name']) ?></div>
                                <div class="small text-muted"><span class="dm-code-pill"><?= e($r['roll_number']) ?></span></div>
                            </td>
                            <td class="small">
                                <div class="fw-semibold text-dark"><?= e($r['quiz_title']) ?></div>
                                <div class="text-muted"><?= e($r['course_code']) ?> &bull; <?= e($r['subject_code']) ?></div>
                            </td>
                            <td class="small">
                                <span class="text-success fw-semibold"><?= (int)$r['correct_answers'] ?> Correct</span> /
                                <span class="text-danger"><?= (int)$r['wrong_answers'] ?> Wrong</span>
                            </td>
                            <td>
                                <span class="fw-bold text-dark"><?= e($r['score']) ?>/<?= e($r['total_marks']) ?></span>
                                <div class="small text-muted"><?= e($r['percentage']) ?>%</div>
                            </td>
                            <td class="small text-muted"><?= e(formatDuration((int)$r['time_taken_seconds'])) ?></td>
                            <td><span class="dm-badge <?= badgeClass($r['status']) ?>"><?= e($r['status']) ?></span></td>
                            <td class="text-end text-nowrap">
                                <button type="button" class="btn btn-sm btn-dm-outline" title="View Scorecard"
                                        onclick='viewResult(<?= json_encode($r, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-eye"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Edit"
                                        onclick='editResult(<?= json_encode($r, JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>)'>
                                    <i class="bi bi-pencil-square text-primary"></i>
                                </button>
                                <button type="button" class="btn btn-sm btn-dm-outline" title="Delete"
                                        data-delete-trigger data-id="<?= (int)$r['id'] ?>"
                                        data-label="<?= e($r['student_name'] . ' - ' . $r['quiz_title']) ?>"
                                        data-url="quiz_results.php">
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
        <div class="small text-muted">Showing <?= count($results) ?> of <?= $totalRows ?> results</div>
        <?= renderPagination($pagination, $_GET) ?>
    </div>
</div>

<!-- Add/Edit Result Modal -->
<div class="modal fade" id="resultFormModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold" id="resModalTitle">Record Quiz Result</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" action="quiz_results.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="resAction" value="add">
                <input type="hidden" name="id" id="resId" value="">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Student *</label>
                            <select class="form-select" name="student_id" id="resStudentId" required>
                                <option value="">-- Select Student --</option>
                                <?php foreach ($allStudents as $st): ?>
                                    <option value="<?= (int)$st['id'] ?>"><?= e($st['full_name'] . ' (' . $st['roll_number'] . ')') ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-12">
                            <label class="form-label fw-semibold small">Quiz *</label>
                            <select class="form-select" name="quiz_id" id="resQuizId" required>
                                <option value="">-- Select Quiz --</option>
                                <?php foreach ($allQuizzes as $qz): ?>
                                    <option value="<?= (int)$qz['id'] ?>" data-marks="<?= (int)$qz['total_marks'] ?>" data-mcqs="<?= (int)$qz['mcq_count'] ?>">
                                        [<?= e($qz['course_code']) ?>] <?= e($qz['title']) ?>
                                    </option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Total Questions *</label>
                            <input type="number" class="form-control" name="total_questions" id="resTotalQ" min="1" value="5" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label fw-semibold small">Correct Answers *</label>
                            <input type="number" class="form-control" name="correct_answers" id="resCorrect" min="0" value="4" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Score *</label>
                            <input type="number" step="0.5" class="form-control" name="score" id="resScore" min="0" value="4" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Total Marks *</label>
                            <input type="number" step="0.5" class="form-control" name="total_marks" id="resTotalM" min="1" value="5" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label fw-semibold small">Time (Seconds)</label>
                            <input type="number" class="form-control" name="time_taken_seconds" id="resTime" min="0" value="300">
                        </div>
                    </div>
                </div>
                <div class="modal-footer bg-light border-0">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-dm-primary btn-sm px-4" id="resSubmitBtn">Save Result</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- View Scorecard Modal -->
<div class="modal fade" id="resultViewModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-award text-success me-2"></i>Quiz Scorecard</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body" id="resViewBody"></div>
            <div class="modal-footer bg-light border-0">
                <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>

<?php
$extraScripts = <<<'HTML'
<script>
document.getElementById('resQuizId')?.addEventListener('change', function () {
    const opt = this.options[this.selectedIndex];
    if (!opt) return;
    const marks = opt.getAttribute('data-marks');
    const mcqs = opt.getAttribute('data-mcqs');
    if (mcqs && Number(mcqs) > 0) document.getElementById('resTotalQ').value = mcqs;
    if (marks && Number(marks) > 0) document.getElementById('resTotalM').value = marks;
});

function openResultModal() {
    document.getElementById('resModalTitle').textContent = 'Record Quiz Result';
    document.getElementById('resAction').value = 'add';
    document.getElementById('resId').value = '';
    document.getElementById('resStudentId').value = '';
    document.getElementById('resQuizId').value = '';
    document.getElementById('resTotalQ').value = '5';
    document.getElementById('resCorrect').value = '4';
    document.getElementById('resScore').value = '4';
    document.getElementById('resTotalM').value = '5';
    document.getElementById('resTime').value = '300';
    document.getElementById('resSubmitBtn').textContent = 'Save Result';
}

function editResult(r) {
    document.getElementById('resModalTitle').textContent = 'Edit Quiz Result';
    document.getElementById('resAction').value = 'edit';
    document.getElementById('resId').value = r.id;
    document.getElementById('resStudentId').value = r.student_id;
    document.getElementById('resQuizId').value = r.quiz_id;
    document.getElementById('resTotalQ').value = r.total_questions;
    document.getElementById('resCorrect').value = r.correct_answers;
    document.getElementById('resScore').value = r.score;
    document.getElementById('resTotalM').value = r.total_marks;
    document.getElementById('resTime').value = r.time_taken_seconds;
    document.getElementById('resSubmitBtn').textContent = 'Update Result';
    bootstrap.Modal.getOrCreateInstance(document.getElementById('resultFormModal')).show();
}

function viewResult(r) {
    const esc = (v) => { const d = document.createElement('div'); d.textContent = v ?? ''; return d.innerHTML; };
    document.getElementById('resViewBody').innerHTML = `
        <div class="d-flex justify-content-between align-items-start mb-3">
            <div>
                <h5 class="fw-bold mb-0">${esc(r.student_name)}</h5>
                <div class="small text-muted">${esc(r.roll_number)} &bull; ${esc(r.email)}</div>
            </div>
            <span class="dm-badge ${r.status === 'Passed' ? 'badge-dm-success' : 'badge-dm-danger'}">${esc(r.status)}</span>
        </div>
        <div class="p-3 bg-light rounded-3 mb-3">
            <div class="small text-muted">${esc(r.course_code)} &bull; ${esc(r.subject_code)}</div>
            <div class="fw-bold text-dark">${esc(r.quiz_title)}</div>
        </div>
        <div class="row g-2 text-center mb-3">
            <div class="col-4"><div class="p-2 border rounded-3"><div class="fw-bold fs-5">${esc(r.score)}/${esc(r.total_marks)}</div><div class="small text-muted">Score</div></div></div>
            <div class="col-4"><div class="p-2 border rounded-3"><div class="fw-bold fs-5">${esc(r.percentage)}%</div><div class="small text-muted">Percentage</div></div></div>
            <div class="col-4"><div class="p-2 border rounded-3"><div class="fw-bold fs-5">${esc(r.correct_answers)}/${esc(r.total_questions)}</div><div class="small text-muted">Correct</div></div></div>
        </div>
        <div class="small text-muted">Attempted on: ${esc(r.attempted_at)} &bull; Time taken: ${esc(r.time_taken_seconds)}s</div>
    `;
    bootstrap.Modal.getOrCreateInstance(document.getElementById('resultViewModal')).show();
}
</script>
HTML;

require_once __DIR__ . '/includes/footer.php';
?>

