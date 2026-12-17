<?php
/**
 * DegreeMate - Admin Dashboard
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();

// Dynamic statistics
$stats = [
    'courses'         => (int)$pdo->query("SELECT COUNT(*) FROM courses")->fetchColumn(),
    'active_courses'  => (int)$pdo->query("SELECT COUNT(*) FROM courses WHERE status = 'Active'")->fetchColumn(),
    'semesters'       => (int)$pdo->query("SELECT COUNT(*) FROM semesters")->fetchColumn(),
    'subjects'        => (int)$pdo->query("SELECT COUNT(*) FROM subjects")->fetchColumn(),
    'materials'       => (int)$pdo->query("SELECT COUNT(*) FROM study_materials")->fetchColumn(),
    'question_papers' => (int)$pdo->query("SELECT COUNT(*) FROM question_papers")->fetchColumn(),
    'important_qa'    => (int)$pdo->query("SELECT COUNT(*) FROM important_qa")->fetchColumn(),
    'quizzes'         => (int)$pdo->query("SELECT COUNT(*) FROM quizzes")->fetchColumn(),
    'quiz_questions'  => (int)$pdo->query("SELECT COUNT(*) FROM quiz_questions")->fetchColumn(),
    'students'        => (int)$pdo->query("SELECT COUNT(*) FROM students")->fetchColumn(),
    'active_students' => (int)$pdo->query("SELECT COUNT(*) FROM students WHERE status = 'Active'")->fetchColumn(),
    'notifications'   => (int)$pdo->query("SELECT COUNT(*) FROM notifications WHERE is_active = 1")->fetchColumn(),
    'bookmarks'       => (int)$pdo->query("SELECT COUNT(*) FROM bookmarks")->fetchColumn(),
    'quiz_results'    => (int)$pdo->query("SELECT COUNT(*) FROM quiz_results")->fetchColumn(),
];

$quizSummary = $pdo->query("
    SELECT
        COALESCE(ROUND(AVG(percentage), 1), 0) AS avg_pct,
        SUM(CASE WHEN status = 'Passed' THEN 1 ELSE 0 END) AS passed_cnt,
        SUM(CASE WHEN status = 'Failed' THEN 1 ELSE 0 END) AS failed_cnt
    FROM quiz_results
")->fetch();

// Resources breakdown by course for chart
$courseBreakdown = $pdo->query("
    SELECT
        c.course_code,
        (SELECT COUNT(*) FROM study_materials m WHERE m.course_id = c.id) AS materials_cnt,
        (SELECT COUNT(*) FROM question_papers qp WHERE qp.course_id = c.id) AS papers_cnt,
        (SELECT COUNT(*) FROM important_qa qa WHERE qa.course_id = c.id) AS qa_cnt,
        (SELECT COUNT(*) FROM quizzes q WHERE q.course_id = c.id) AS quizzes_cnt,
        (SELECT COUNT(*) FROM students s WHERE s.course_id = c.id) AS students_cnt
    FROM courses c
    ORDER BY c.id ASC
")->fetchAll();

// Recent Study Materials
$recentMaterials = $pdo->query("
    SELECT m.id, m.title, m.material_type, m.file_size, m.created_at,
           c.course_code, s.semester_name, sub.subject_code
    FROM study_materials m
    JOIN courses c ON c.id = m.course_id
    JOIN semesters s ON s.id = m.semester_id
    JOIN subjects sub ON sub.id = m.subject_id
    ORDER BY m.created_at DESC, m.id DESC
    LIMIT 5
")->fetchAll();

// Recent Quiz Results
$recentResults = $pdo->query("
    SELECT qr.id, qr.score, qr.total_marks, qr.percentage, qr.status, qr.attempted_at,
           st.full_name AS student_name, st.roll_number, q.title AS quiz_title
    FROM quiz_results qr
    JOIN students st ON st.id = qr.student_id
    JOIN quizzes q ON q.id = qr.quiz_id
    ORDER BY qr.attempted_at DESC, qr.id DESC
    LIMIT 5
")->fetchAll();

$pageTitle = 'Dashboard';
$pageSubtitle = 'Real-time overview of courses, study materials, assessments, and students';
$activePage = 'dashboard';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<!-- Quick Actions Banner -->
<div class="dm-card p-3 p-md-4 mb-4" style="background: linear-gradient(135deg, #ffffff 0%, #f0fdfa 55%, #e0f2fe 100%);">
    <div class="d-flex flex-wrap align-items-center justify-content-between gap-3">
        <div>
            <span class="dm-badge badge-dm-teal mb-2"><i class="bi bi-stars"></i> DegreeMate Control Center</span>
            <h4 class="fw-bold mb-1 text-dark">Welcome back, <?= e($_SESSION['admin_name'] ?? 'Admin') ?></h4>
            <p class="text-muted mb-0 small">Manage academic courses, upload PDF notes &amp; question papers, configure MCQ quizzes, and track student performance.</p>
        </div>
        <div class="d-flex flex-wrap gap-2">
            <a href="materials.php?open=add" class="btn btn-dm-primary btn-sm">
                <i class="bi bi-file-earmark-plus me-1"></i>Upload Material
            </a>
            <a href="question_papers.php?open=add" class="btn btn-dm-outline btn-sm">
                <i class="bi bi-file-text me-1 text-primary"></i>Add Paper
            </a>
            <a href="quizzes.php?open=add" class="btn btn-dm-outline btn-sm">
                <i class="bi bi-plus-circle me-1 text-success"></i>New Quiz
            </a>
            <a href="notifications.php?open=add" class="btn btn-dm-outline btn-sm">
                <i class="bi bi-megaphone me-1 text-warning"></i>Send Alert
            </a>
        </div>
    </div>
</div>

<!-- Dynamic Stat Cards Row 1 -->
<div class="row g-3 mb-4">
    <div class="col-6 col-md-4 col-xl-2">
        <a href="courses.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex justify-content-between align-items-start mb-2">
                    <div class="dm-stat-icon teal"><i class="bi bi-journal-bookmark-fill"></i></div>
                    <span class="dm-badge badge-dm-success"><?= $stats['active_courses'] ?> Active</span>
                </div>
                <div class="fs-3 fw-bold text-dark"><?= $stats['courses'] ?></div>
                <div class="small text-muted fw-medium">Courses</div>
            </div>
        </a>
    </div>

    <div class="col-6 col-md-4 col-xl-2">
        <a href="semesters.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex justify-content-between align-items-start mb-2">
                    <div class="dm-stat-icon blue"><i class="bi bi-calendar3-range-fill"></i></div>
                </div>
                <div class="fs-3 fw-bold text-dark"><?= $stats['semesters'] ?></div>
                <div class="small text-muted fw-medium">Semesters</div>
            </div>
        </a>
    </div>

    <div class="col-6 col-md-4 col-xl-2">
        <a href="subjects.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex justify-content-between align-items-start mb-2">
                    <div class="dm-stat-icon cyan"><i class="bi bi-book-half"></i></div>
                </div>
                <div class="fs-3 fw-bold text-dark"><?= $stats['subjects'] ?></div>
                <div class="small text-muted fw-medium">Subjects</div>
            </div>
        </a>
    </div>

    <div class="col-6 col-md-4 col-xl-2">
        <a href="materials.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex justify-content-between align-items-start mb-2">
                    <div class="dm-stat-icon emerald"><i class="bi bi-file-earmark-pdf-fill"></i></div>
                </div>
                <div class="fs-3 fw-bold text-dark"><?= $stats['materials'] ?></div>
                <div class="small text-muted fw-medium">Study Materials</div>
            </div>
        </a>
    </div>

    <div class="col-6 col-md-4 col-xl-2">
        <a href="question_papers.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex justify-content-between align-items-start mb-2">
                    <div class="dm-stat-icon indigo"><i class="bi bi-file-text-fill"></i></div>
                </div>
                <div class="fs-3 fw-bold text-dark"><?= $stats['question_papers'] ?></div>
                <div class="small text-muted fw-medium">Question Papers</div>
            </div>
        </a>
    </div>

    <div class="col-6 col-md-4 col-xl-2">
        <a href="important_qa.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex justify-content-between align-items-start mb-2">
                    <div class="dm-stat-icon amber"><i class="bi bi-patch-question-fill"></i></div>
                </div>
                <div class="fs-3 fw-bold text-dark"><?= $stats['important_qa'] ?></div>
                <div class="small text-muted fw-medium">Important Q&amp;A</div>
            </div>
        </a>
    </div>
</div>

<!-- Dynamic Stat Cards Row 2 -->
<div class="row g-3 mb-4">
    <div class="col-sm-6 col-xl-3">
        <a href="quizzes.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex align-items-center gap-3">
                    <div class="dm-stat-icon teal"><i class="bi bi-ui-checks-grid"></i></div>
                    <div>
                        <div class="fs-4 fw-bold text-dark"><?= $stats['quizzes'] ?> <span class="fs-6 fw-normal text-muted">/ <?= $stats['quiz_questions'] ?> MCQs</span></div>
                        <div class="small text-muted">Quizzes &amp; Question Bank</div>
                    </div>
                </div>
            </div>
        </a>
    </div>

    <div class="col-sm-6 col-xl-3">
        <a href="students.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex align-items-center gap-3">
                    <div class="dm-stat-icon blue"><i class="bi bi-people-fill"></i></div>
                    <div>
                        <div class="fs-4 fw-bold text-dark"><?= $stats['students'] ?> <span class="fs-6 fw-normal text-success">(<?= $stats['active_students'] ?> Active)</span></div>
                        <div class="small text-muted">Registered Students</div>
                    </div>
                </div>
            </div>
        </a>
    </div>

    <div class="col-sm-6 col-xl-3">
        <a href="quiz_results.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex align-items-center gap-3">
                    <div class="dm-stat-icon emerald"><i class="bi bi-award-fill"></i></div>
                    <div>
                        <div class="fs-4 fw-bold text-dark"><?= $stats['quiz_results'] ?> <span class="fs-6 fw-normal text-muted">(<?= e($quizSummary['avg_pct']) ?>% Avg)</span></div>
                        <div class="small text-muted">Quiz Attempts &amp; Scores</div>
                    </div>
                </div>
            </div>
        </a>
    </div>

    <div class="col-sm-6 col-xl-3">
        <a href="bookmarks.php" class="text-decoration-none text-reset">
            <div class="dm-stat-card">
                <div class="d-flex align-items-center gap-3">
                    <div class="dm-stat-icon cyan"><i class="bi bi-bookmark-star-fill"></i></div>
                    <div>
                        <div class="fs-4 fw-bold text-dark"><?= $stats['bookmarks'] ?> <span class="fs-6 fw-normal text-muted">&bull; <?= $stats['notifications'] ?> Alerts</span></div>
                        <div class="small text-muted">Bookmarks &amp; Notifications</div>
                    </div>
                </div>
            </div>
        </a>
    </div>
</div>

<!-- Charts Row -->
<div class="row g-4 mb-4">
    <div class="col-lg-8">
        <div class="dm-card p-4 h-100">
            <div class="d-flex justify-content-between align-items-center mb-3">
                <div>
                    <h5 class="fw-bold mb-0">Content Distribution by Course</h5>
                    <div class="small text-muted">Materials, Question Papers, Important Q&amp;As, and Quizzes per course</div>
                </div>
                <span class="dm-badge badge-dm-teal">Live Data</span>
            </div>
            <div style="height: 280px;">
                <canvas id="courseResourcesChart"></canvas>
            </div>
        </div>
    </div>

    <div class="col-lg-4">
        <div class="dm-card p-4 h-100 d-flex flex-column justify-content-between">
            <div>
                <h5 class="fw-bold mb-0">Quiz Pass / Fail Ratio</h5>
                <div class="small text-muted mb-3">Overall student quiz outcomes</div>
            </div>
            <div style="height: 210px;" class="d-flex align-items-center justify-content-center">
                <canvas id="quizOutcomeChart"></canvas>
            </div>
            <div class="d-flex justify-content-around pt-3 border-top text-center small">
                <div>
                    <div class="fw-bold text-success fs-5"><?= (int)($quizSummary['passed_cnt'] ?? 0) ?></div>
                    <div class="text-muted">Passed</div>
                </div>
                <div>
                    <div class="fw-bold text-danger fs-5"><?= (int)($quizSummary['failed_cnt'] ?? 0) ?></div>
                    <div class="text-muted">Failed</div>
                </div>
                <div>
                    <div class="fw-bold text-primary fs-5"><?= e($quizSummary['avg_pct']) ?>%</div>
                    <div class="text-muted">Avg Score</div>
                </div>
            </div>
        </div>
    </div>
</div>

<!-- Recent Activity Tables -->
<div class="row g-4">
    <div class="col-lg-6">
        <div class="dm-card overflow-hidden h-100">
            <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center bg-white">
                <h6 class="fw-bold mb-0"><i class="bi bi-file-earmark-pdf text-success me-2"></i>Recent Study Materials</h6>
                <a href="materials.php" class="small text-decoration-none fw-semibold" style="color:var(--dm-primary);">View All &rarr;</a>
            </div>
            <div class="table-responsive">
                <table class="table table-dm align-middle">
                    <thead>
                        <tr>
                            <th>Title</th>
                            <th>Course / Sub</th>
                            <th>Type</th>
                            <th>Action</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (!$recentMaterials): ?>
                            <tr><td colspan="4" class="text-center text-muted py-4">No study materials uploaded yet.</td></tr>
                        <?php else: ?>
                            <?php foreach ($recentMaterials as $m): ?>
                                <tr>
                                    <td>
                                        <div class="fw-semibold text-dark"><?= e($m['title']) ?></div>
                                        <div class="small text-muted"><?= e(formatBytes((int)$m['file_size'])) ?></div>
                                    </td>
                                    <td>
                                        <span class="dm-code-pill"><?= e($m['course_code']) ?></span>
                                        <div class="small text-muted mt-1"><?= e($m['semester_name']) ?> &bull; <?= e($m['subject_code']) ?></div>
                                    </td>
                                    <td><span class="dm-badge <?= badgeClass($m['material_type']) ?>"><?= e($m['material_type']) ?></span></td>
                                    <td>
                                        <a href="view_pdf.php?type=material&id=<?= (int)$m['id'] ?>" target="_blank" class="btn btn-sm btn-dm-outline" title="View PDF">
                                            <i class="bi bi-eye"></i>
                                        </a>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                        <?php endif; ?>
                    </tbody>
                </table>
            </div>
        </div>
    </div>

    <div class="col-lg-6">
        <div class="dm-card overflow-hidden h-100">
            <div class="px-4 py-3 border-bottom d-flex justify-content-between align-items-center bg-white">
                <h6 class="fw-bold mb-0"><i class="bi bi-bar-chart-line text-primary me-2"></i>Recent Quiz Results</h6>
                <a href="quiz_results.php" class="small text-decoration-none fw-semibold" style="color:var(--dm-primary);">View All &rarr;</a>
            </div>
            <div class="table-responsive">
                <table class="table table-dm align-middle">
                    <thead>
                        <tr>
                            <th>Student</th>
                            <th>Quiz</th>
                            <th>Score</th>
                            <th>Status</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (!$recentResults): ?>
                            <tr><td colspan="4" class="text-center text-muted py-4">No quiz attempts recorded yet.</td></tr>
                        <?php else: ?>
                            <?php foreach ($recentResults as $r): ?>
                                <tr>
                                    <td>
                                        <div class="fw-semibold text-dark"><?= e($r['student_name']) ?></div>
                                        <div class="small text-muted"><?= e($r['roll_number']) ?></div>
                                    </td>
                                    <td class="small"><?= e($r['quiz_title']) ?></td>
                                    <td>
                                        <span class="fw-semibold"><?= e($r['score']) ?>/<?= e($r['total_marks']) ?></span>
                                        <div class="small text-muted"><?= e($r['percentage']) ?>%</div>
                                    </td>
                                    <td><span class="dm-badge <?= badgeClass($r['status']) ?>"><?= e($r['status']) ?></span></td>
                                </tr>
                            <?php endforeach; ?>
                        <?php endif; ?>
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</div>

<?php
$chartLabels = array_column($courseBreakdown, 'course_code');
$chartMaterials = array_map('intval', array_column($courseBreakdown, 'materials_cnt'));
$chartPapers = array_map('intval', array_column($courseBreakdown, 'papers_cnt'));
$chartQa = array_map('intval', array_column($courseBreakdown, 'qa_cnt'));
$chartQuizzes = array_map('intval', array_column($courseBreakdown, 'quizzes_cnt'));
$passedCount = (int)($quizSummary['passed_cnt'] ?? 0);
$failedCount = (int)($quizSummary['failed_cnt'] ?? 0);

$extraScripts = '<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.3/dist/chart.umd.min.js"></script>
<script>
document.addEventListener("DOMContentLoaded", () => {
    if (typeof Chart === "undefined") return;
    const ctx1 = document.getElementById("courseResourcesChart");
    if (ctx1) {
        new Chart(ctx1, {
            type: "bar",
            data: {
                labels: ' . json_encode($chartLabels) . ',
                datasets: [
                    { label: "Study Materials", data: ' . json_encode($chartMaterials) . ', backgroundColor: "#0d9488", borderRadius: 6 },
                    { label: "Question Papers", data: ' . json_encode($chartPapers) . ', backgroundColor: "#0284c7", borderRadius: 6 },
                    { label: "Important Q&A", data: ' . json_encode($chartQa) . ', backgroundColor: "#14b8a6", borderRadius: 6 },
                    { label: "Quizzes", data: ' . json_encode($chartQuizzes) . ', backgroundColor: "#38bdf8", borderRadius: 6 }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: { legend: { position: "bottom" } },
                scales: {
                    y: { beginAtZero: true, ticks: { precision: 0 }, grid: { color: "#f1f5f9" } },
                    x: { grid: { display: false } }
                }
            }
        });
    }

    const ctx2 = document.getElementById("quizOutcomeChart");
    if (ctx2) {
        new Chart(ctx2, {
            type: "doughnut",
            data: {
                labels: ["Passed", "Failed"],
                datasets: [{
                    data: [' . $passedCount . ', ' . $failedCount . '],
                    backgroundColor: ["#0d9488", "#ef4444"],
                    borderWidth: 0
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: "68%",
                plugins: { legend: { position: "bottom" } }
            }
        });
    }
});
</script>';

require_once __DIR__ . '/includes/footer.php';
?>

