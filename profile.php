<?php
/**
 * DegreeMate - Admin Profile & Security Settings
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$adminId = (int)$_SESSION['admin_id'];

$stmt = $pdo->prepare('SELECT id, full_name, username, email, role, status, last_login, created_at FROM admins WHERE id = ?');
$stmt->execute([$adminId]);
$admin = $stmt->fetch();

if (!$admin) {
    destroyAdminSession();
    redirect('login.php');
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf('profile.php');
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'update_profile') {
        $fullName = trim((string)($_POST['full_name'] ?? ''));
        $email    = strtolower(trim((string)($_POST['email'] ?? '')));

        if ($fullName === '' || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            setFlash('danger', 'Please provide a valid full name and email address.');
            redirect('profile.php');
        }

        try {
            $upd = $pdo->prepare('UPDATE admins SET full_name = ?, email = ? WHERE id = ?');
            $upd->execute([$fullName, $email, $adminId]);
            $_SESSION['admin_name'] = $fullName;
            $_SESSION['admin_email'] = $email;
            setFlash('success', 'Profile details updated successfully.');
        } catch (PDOException $e) {
            setFlash('danger', 'Email address is already in use by another admin.');
        }
        redirect('profile.php');
    }

    if ($action === 'change_password') {
        $currentPass = (string)($_POST['current_password'] ?? '');
        $newPass     = (string)($_POST['new_password'] ?? '');
        $confirmPass = (string)($_POST['confirm_password'] ?? '');

        $passStmt = $pdo->prepare('SELECT password_hash FROM admins WHERE id = ?');
        $passStmt->execute([$adminId]);
        $row = $passStmt->fetch();

        if (!$row || !password_verify($currentPass, $row['password_hash'])) {
            setFlash('danger', 'Current password is incorrect.');
            redirect('profile.php');
        }

        if (strlen($newPass) < 8) {
            setFlash('danger', 'New password must be at least 8 characters long.');
            redirect('profile.php');
        }

        if ($newPass !== $confirmPass) {
            setFlash('danger', 'New password and confirmation do not match.');
            redirect('profile.php');
        }

        $newHash = password_hash($newPass, PASSWORD_BCRYPT);
        $pdo->prepare('UPDATE admins SET password_hash = ? WHERE id = ?')->execute([$newHash, $adminId]);
        setFlash('success', 'Password changed securely.');
        redirect('profile.php');
    }
}

$pageTitle = 'Admin Profile';
$pageSubtitle = 'Manage your administrator details and account security';
$activePage = 'profile';

require_once __DIR__ . '/includes/header.php';
require_once __DIR__ . '/includes/sidebar.php';
require_once __DIR__ . '/includes/topbar.php';
?>

<div class="row g-4">
    <div class="col-lg-6">
        <div class="dm-card p-4 h-100">
            <h5 class="fw-bold mb-3"><i class="bi bi-person-circle text-primary me-2"></i>Profile Information</h5>
            <form method="POST" action="profile.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" value="update_profile">
                <div class="mb-3">
                    <label class="form-label small fw-semibold">Username</label>
                    <input type="text" class="form-control bg-light" value="<?= e($admin['username']) ?>" readonly>
                </div>
                <div class="mb-3">
                    <label class="form-label small fw-semibold">Full Name *</label>
                    <input type="text" class="form-control" name="full_name" value="<?= e($admin['full_name']) ?>" required>
                </div>
                <div class="mb-3">
                    <label class="form-label small fw-semibold">Email Address *</label>
                    <input type="email" class="form-control" name="email" value="<?= e($admin['email']) ?>" required>
                </div>
                <div class="mb-4 small text-muted">
                    Role: <span class="dm-badge badge-dm-teal"><?= e($admin['role']) ?></span> &bull;
                    Last Login: <?= e($admin['last_login'] ?: 'Current Session') ?>
                </div>
                <button type="submit" class="btn btn-dm-primary btn-sm px-4">Update Profile</button>
            </form>
        </div>
    </div>

    <div class="col-lg-6">
        <div class="dm-card p-4 h-100">
            <h5 class="fw-bold mb-3"><i class="bi bi-shield-lock text-success me-2"></i>Change Password</h5>
            <form method="POST" action="profile.php">
                <?= csrfField() ?>
                <input type="hidden" name="action" value="change_password">
                <div class="mb-3">
                    <label class="form-label small fw-semibold">Current Password *</label>
                    <input type="password" class="form-control" name="current_password" required>
                </div>
                <div class="mb-3">
                    <label class="form-label small fw-semibold">New Password * (Min 8 characters)</label>
                    <input type="password" class="form-control" name="new_password" minlength="8" required>
                </div>
                <div class="mb-4">
                    <label class="form-label small fw-semibold">Confirm New Password *</label>
                    <input type="password" class="form-control" name="confirm_password" minlength="8" required>
                </div>
                <button type="submit" class="btn btn-dm-primary btn-sm px-4">Update Password</button>
            </form>
        </div>
    </div>
</div>

<?php require_once __DIR__ . '/includes/footer.php'; ?>

