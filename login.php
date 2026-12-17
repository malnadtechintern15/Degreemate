<?php
/**
 * DegreeMate - Secure Admin Login
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';

if (isAdminLoggedIn()) {
    redirect('index.php');
}

$error = '';
$usernameInput = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    if (!verifyCsrf()) {
        $error = 'Invalid security token. Please refresh the page and try again.';
    } else {
        $usernameInput = trim((string)($_POST['username'] ?? ''));
        $password = (string)($_POST['password'] ?? '');

        if ($usernameInput === '' || $password === '') {
            $error = 'Please enter both your username/email and password.';
        } else {
            $pdo = getDB();
            $stmt = $pdo->prepare('SELECT * FROM admins WHERE (username = ? OR email = ?) LIMIT 1');
            $stmt->execute([$usernameInput, $usernameInput]);
            $admin = $stmt->fetch();

            if ($admin && password_verify($password, $admin['password_hash'])) {
                if ($admin['status'] !== 'Active') {
                    $error = 'Your administrator account is currently inactive.';
                } else {
                    $upd = $pdo->prepare('UPDATE admins SET last_login = NOW() WHERE id = ?');
                    $upd->execute([$admin['id']]);
                    loginAdminSession($admin);
                    setFlash('success', 'Welcome back, ' . $admin['full_name'] . '!');
                    redirect('index.php');
                }
            } else {
                $error = 'Invalid username/email or password.';
            }
        }
    }
}

$flashes = getFlashes();
$loggedOut = isset($_GET['logged_out']) && $_GET['logged_out'] === '1';
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Admin Login | <?= e(APP_NAME) ?> &ndash; <?= e(APP_TAGLINE) ?></title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <link href="assets/css/admin.css" rel="stylesheet">
</head>
<body class="dm-login-body">

<div class="dm-login-card">
    <div class="dm-login-header">
        <div class="d-inline-flex align-items-center justify-content-center rounded-4 bg-white bg-opacity-25 mb-3" style="width:60px;height:60px;">
            <i class="bi bi-mortarboard-fill fs-2 text-white"></i>
        </div>
        <h3 class="fw-bold mb-1">DegreeMate</h3>
        <p class="mb-0 small opacity-75">Study Materials Hub &bull; Admin Control Panel</p>
    </div>

    <div class="p-4 p-md-5">
        <?php if ($loggedOut): ?>
            <div class="alert alert-success d-flex align-items-center gap-2 py-2 small" role="alert">
                <i class="bi bi-check-circle-fill"></i>
                <span>You have been securely logged out.</span>
            </div>
        <?php endif; ?>

        <?php foreach ($flashes as $f): ?>
            <div class="alert alert-<?= e($f['type']) ?> py-2 small" role="alert">
                <?= e($f['message']) ?>
            </div>
        <?php endforeach; ?>

        <?php if ($error !== ''): ?>
            <div class="alert alert-danger d-flex align-items-center gap-2 py-2 small" role="alert">
                <i class="bi bi-exclamation-triangle-fill"></i>
                <span><?= e($error) ?></span>
            </div>
        <?php endif; ?>

        <form method="POST" action="login.php" novalidate>
            <?= csrfField() ?>
            <div class="mb-3">
                <label for="username" class="form-label fw-semibold small text-secondary">Username or Email</label>
                <div class="input-group">
                    <span class="input-group-text bg-light border-end-0 text-muted"><i class="bi bi-person"></i></span>
                    <input type="text" class="form-control border-start-0" id="username" name="username"
                           value="<?= e($usernameInput) ?>" placeholder="admin or admin@degreemate.edu" required autofocus>
                </div>
            </div>

            <div class="mb-4">
                <label for="password" class="form-label fw-semibold small text-secondary">Password</label>
                <div class="input-group">
                    <span class="input-group-text bg-light border-end-0 text-muted"><i class="bi bi-lock"></i></span>
                    <input type="password" class="form-control border-start-0 border-end-0" id="password" name="password"
                           placeholder="Enter your password" required>
                    <button class="btn btn-light border border-start-0 text-muted" type="button" data-toggle-password="password" aria-label="Toggle password">
                        <i class="bi bi-eye"></i>
                    </button>
                </div>
            </div>

            <button type="submit" class="btn btn-dm-primary w-100 py-2 fs-6">
                <i class="bi bi-box-arrow-in-right me-2"></i>Sign In to Dashboard
            </button>
        </form>

        <div class="mt-4 p-3 rounded-3 bg-light border small text-secondary">
            <div class="fw-semibold text-dark mb-1"><i class="bi bi-shield-lock text-success me-1"></i>Default Admin Credentials</div>
            <div>Username: <code>admin</code> &nbsp;|&nbsp; Password: <code>Admin@123</code></div>
        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="assets/js/admin.js"></script>
</body>
</html>

