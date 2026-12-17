<?php
/**
 * DegreeMate - Shared Top Navigation Bar & Flash Alerts
 */
declare(strict_types=1);
$pageTitle = $pageTitle ?? 'Dashboard';
$pageSubtitle = $pageSubtitle ?? '';
$adminName = $_SESSION['admin_name'] ?? 'Administrator';
$adminRole = $_SESSION['admin_role'] ?? 'Admin';
$initials = strtoupper(substr(preg_replace('/[^A-Za-z]/', '', $adminName) ?: 'AD', 0, 2));
$flashes = getFlashes();
?>
<div class="dm-main">
    <header class="dm-topbar">
        <div class="d-flex align-items-center gap-3">
            <button type="button" class="btn btn-sm btn-dm-outline px-2 py-1" id="sidebarToggleBtn" aria-label="Toggle Sidebar">
                <i class="bi bi-list fs-5"></i>
            </button>
            <div>
                <h2 class="dm-page-title"><?= e($pageTitle) ?></h2>
                <?php if ($pageSubtitle !== ''): ?>
                    <div class="small text-muted d-none d-sm-block"><?= e($pageSubtitle) ?></div>
                <?php endif; ?>
            </div>
        </div>

        <div class="d-flex align-items-center gap-2 gap-md-3">
            <a href="materials.php" class="btn btn-sm btn-dm-outline d-none d-md-inline-flex align-items-center gap-1" title="Upload Study Material">
                <i class="bi bi-cloud-arrow-up text-success"></i> Upload PDF
            </a>
            <a href="notifications.php" class="btn btn-sm btn-dm-outline position-relative" title="Notifications">
                <i class="bi bi-bell"></i>
            </a>

            <div class="dropdown">
                <button class="btn btn-sm btn-light border rounded-pill d-flex align-items-center gap-2 ps-1 pe-3 py-1 dropdown-toggle" type="button" data-bs-toggle="dropdown" aria-expanded="false">
                    <span class="dm-avatar"><?= e($initials) ?></span>
                    <span class="d-none d-sm-inline text-start lh-sm">
                        <span class="d-block fw-semibold small text-dark"><?= e($adminName) ?></span>
                        <span class="d-block text-muted" style="font-size: 0.7rem;"><?= e($adminRole) ?></span>
                    </span>
                </button>
                <ul class="dropdown-menu dropdown-menu-end shadow-sm border">
                    <li class="px-3 py-2 border-bottom">
                        <div class="fw-semibold small"><?= e($adminName) ?></div>
                        <div class="text-muted" style="font-size: 0.75rem;"><?= e($_SESSION['admin_email'] ?? '') ?></div>
                    </li>
                    <li><a class="dropdown-item py-2" href="profile.php"><i class="bi bi-person-gear me-2 text-primary"></i>Profile &amp; Password</a></li>
                    <li><a class="dropdown-item py-2" href="index.php"><i class="bi bi-speedometer2 me-2 text-success"></i>Dashboard</a></li>
                    <li><hr class="dropdown-divider"></li>
                    <li><a class="dropdown-item py-2 text-danger" href="logout.php"><i class="bi bi-box-arrow-right me-2"></i>Logout</a></li>
                </ul>
            </div>
        </div>
    </header>

    <main class="dm-content">
        <?php foreach ($flashes as $flash): ?>
            <?php
            $type = $flash['type'] ?? 'info';
            $icon = match ($type) {
                'success' => 'bi-check-circle-fill',
                'danger'  => 'bi-exclamation-octagon-fill',
                'warning' => 'bi-exclamation-triangle-fill',
                default   => 'bi-info-circle-fill',
            };
            ?>
            <div class="alert alert-<?= e($type) ?> alert-dismissible fade show dm-auto-dismiss d-flex align-items-center gap-2 shadow-sm border-0" role="alert">
                <i class="bi <?= e($icon) ?>"></i>
                <div><?= e($flash['message'] ?? '') ?></div>
                <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
            </div>
        <?php endforeach; ?>

