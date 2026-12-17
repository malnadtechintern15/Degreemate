<?php
/**
 * DegreeMate - Shared Admin Sidebar
 * Expects: $activePage (string)
 */
declare(strict_types=1);
$activePage = $activePage ?? 'dashboard';
?>
<aside class="dm-sidebar" id="dmSidebar">
    <a href="index.php" class="dm-brand">
        <div class="dm-brand-icon">
            <i class="bi bi-mortarboard-fill"></i>
        </div>
        <div class="dm-brand-text">
            <h1>DegreeMate</h1>
            <span>Study Materials Hub</span>
        </div>
    </a>

    <nav class="dm-sidebar-nav">
        <div class="dm-nav-section">Overview</div>
        <a href="index.php" class="dm-nav-link <?= $activePage === 'dashboard' ? 'active' : '' ?>">
            <i class="bi bi-grid-1x2-fill"></i><span>Dashboard</span>
        </a>

        <div class="dm-nav-section">Academic Structure</div>
        <a href="courses.php" class="dm-nav-link <?= $activePage === 'courses' ? 'active' : '' ?>">
            <i class="bi bi-journal-bookmark-fill"></i><span>Courses</span>
        </a>
        <a href="semesters.php" class="dm-nav-link <?= $activePage === 'semesters' ? 'active' : '' ?>">
            <i class="bi bi-calendar3-range-fill"></i><span>Semesters</span>
        </a>
        <a href="subjects.php" class="dm-nav-link <?= $activePage === 'subjects' ? 'active' : '' ?>">
            <i class="bi bi-book-half"></i><span>Subjects</span>
        </a>

        <div class="dm-nav-section">Study Resources</div>
        <a href="materials.php" class="dm-nav-link <?= $activePage === 'materials' ? 'active' : '' ?>">
            <i class="bi bi-file-earmark-pdf-fill"></i><span>Study Materials</span>
        </a>
        <a href="question_papers.php" class="dm-nav-link <?= $activePage === 'question_papers' ? 'active' : '' ?>">
            <i class="bi bi-file-text-fill"></i><span>Question Papers</span>
        </a>
        <a href="important_qa.php" class="dm-nav-link <?= $activePage === 'important_qa' ? 'active' : '' ?>">
            <i class="bi bi-patch-question-fill"></i><span>Important Q&amp;A</span>
        </a>

        <div class="dm-nav-section">Assessments</div>
        <a href="quizzes.php" class="dm-nav-link <?= $activePage === 'quizzes' ? 'active' : '' ?>">
            <i class="bi bi-ui-checks-grid"></i><span>Quizzes</span>
        </a>
        <a href="quiz_questions.php" class="dm-nav-link <?= $activePage === 'quiz_questions' ? 'active' : '' ?>">
            <i class="bi bi-list-check"></i><span>MCQs &amp; Answer Keys</span>
        </a>
        <a href="quiz_results.php" class="dm-nav-link <?= $activePage === 'quiz_results' ? 'active' : '' ?>">
            <i class="bi bi-bar-chart-line-fill"></i><span>Quiz Results</span>
        </a>

        <div class="dm-nav-section">Students &amp; Engagement</div>
        <a href="students.php" class="dm-nav-link <?= $activePage === 'students' ? 'active' : '' ?>">
            <i class="bi bi-people-fill"></i><span>Students</span>
        </a>
        <a href="notifications.php" class="dm-nav-link <?= $activePage === 'notifications' ? 'active' : '' ?>">
            <i class="bi bi-bell-fill"></i><span>Notifications</span>
        </a>
        <a href="bookmarks.php" class="dm-nav-link <?= $activePage === 'bookmarks' ? 'active' : '' ?>">
            <i class="bi bi-bookmark-star-fill"></i><span>Bookmarks</span>
        </a>

        <div class="dm-nav-section">Account</div>
        <a href="profile.php" class="dm-nav-link <?= $activePage === 'profile' ? 'active' : '' ?>">
            <i class="bi bi-person-gear"></i><span>Admin Profile</span>
        </a>
        <a href="logout.php" class="dm-nav-link text-danger">
            <i class="bi bi-box-arrow-right text-danger"></i><span>Logout</span>
        </a>
    </nav>

    <div class="dm-sidebar-footer">
        <div class="d-flex align-items-center justify-content-between small text-muted">
            <span>Admin Portal v<?= e(APP_VERSION) ?></span>
            <span class="dm-badge badge-dm-teal">Online</span>
        </div>
    </div>
</aside>

