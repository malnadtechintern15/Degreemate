<?php
/**
 * DegreeMate - Authentication, Security, CSRF, Flash & Upload Helpers
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/config.php';
require_once __DIR__ . '/../config/database.php';

/**
 * Starts a hardened PHP session once.
 */
function startSecureSession(): void
{
    if (session_status() === PHP_SESSION_ACTIVE) {
        return;
    }

    ini_set('session.use_strict_mode', '1');
    ini_set('session.use_only_cookies', '1');

    $isHttps = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off')
        || (isset($_SERVER['SERVER_PORT']) && (int)$_SERVER['SERVER_PORT'] === 443);

    session_set_cookie_params([
        'lifetime' => 0,
        'path'     => '/',
        'domain'   => '',
        'secure'   => $isHttps,
        'httponly' => true,
        'samesite' => 'Lax',
    ]);

    session_name('DEGREEMATE_ADMINSESS');
    session_start();
}

/**
 * Checks whether an admin is currently authenticated.
 */
function isAdminLoggedIn(): bool
{
    startSecureSession();

    if (empty($_SESSION['admin_id']) || empty($_SESSION['admin_username'])) {
        return false;
    }

    if (isset($_SESSION['last_activity']) && (time() - (int)$_SESSION['last_activity']) > SESSION_LIFETIME_SECONDS) {
        destroyAdminSession();
        return false;
    }

    $_SESSION['last_activity'] = time();
    return true;
}

/**
 * Enforces admin authentication on protected pages.
 */
function requireAdminLogin(): void
{
    if (!isAdminLoggedIn()) {
        setFlash('warning', 'Please sign in to access the DegreeMate Admin Panel.');
        redirect('login.php');
    }
}

/**
 * Logs in an admin user and regenerates the session ID.
 */
function loginAdminSession(array $admin): void
{
    startSecureSession();
    session_regenerate_id(true);

    $_SESSION['admin_id']        = (int)$admin['id'];
    $_SESSION['admin_username']  = $admin['username'];
    $_SESSION['admin_name']      = $admin['full_name'];
    $_SESSION['admin_email']     = $admin['email'];
    $_SESSION['admin_role']      = $admin['role'];
    $_SESSION['last_activity']   = time();

    // Rotate CSRF token on login
    $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
}

/**
 * Completely destroys the current admin session.
 */
function destroyAdminSession(): void
{
    startSecureSession();
    $_SESSION = [];

    if (ini_get('session.use_cookies')) {
        $params = session_get_cookie_params();
        setcookie(
            session_name(),
            '',
            time() - 42000,
            $params['path'],
            $params['domain'],
            (bool)$params['secure'],
            (bool)$params['httponly']
        );
    }

    session_destroy();
}

/**
 * Returns or generates the session CSRF token.
 */
function csrfToken(): string
{
    startSecureSession();
    if (empty($_SESSION['csrf_token'])) {
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['csrf_token'];
}

/**
 * Outputs a hidden CSRF input field.
 */
function csrfField(): string
{
    return '<input type="hidden" name="csrf_token" value="' . e(csrfToken()) . '">';
}

/**
 * Validates the submitted CSRF token.
 */
function verifyCsrf(?string $token = null): bool
{
    startSecureSession();
    $submitted = $token ?? ($_POST['csrf_token'] ?? '');
    if (!is_string($submitted) || $submitted === '' || empty($_SESSION['csrf_token'])) {
        return false;
    }
    return hash_equals($_SESSION['csrf_token'], $submitted);
}

/**
 * Aborts or redirects with an error if CSRF verification fails.
 */
function requireValidCsrf(string $redirectTo = 'index.php'): void
{
    if (!verifyCsrf()) {
        setFlash('danger', 'Security validation failed (invalid CSRF token). Please try again.');
        redirect($redirectTo);
    }
}

/**
 * Stores a one-time flash message in session.
 */
function setFlash(string $type, string $message): void
{
    startSecureSession();
    $_SESSION['flash_messages'][] = [
        'type'    => $type,
        'message' => $message,
    ];
}

/**
 * Retrieves and clears all queued flash messages.
 */
function getFlashes(): array
{
    startSecureSession();
    $messages = $_SESSION['flash_messages'] ?? [];
    unset($_SESSION['flash_messages']);
    return is_array($messages) ? $messages : [];
}

/**
 * Escapes text for safe HTML output.
 */
function e(mixed $value): string
{
    return htmlspecialchars((string)($value ?? ''), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

/**
 * Redirects cleanly to a local path.
 */
function redirect(string $path): never
{
    header('Location: ' . $path);
    exit;
}

/**
 * Formats byte sizes into human-readable strings.
 */
function formatBytes(int $bytes): string
{
    if ($bytes <= 0) {
        return '0 KB';
    }
    $units = ['B', 'KB', 'MB', 'GB'];
    $pow = (int)floor(log($bytes, 1024));
    $pow = min($pow, count($units) - 1);
    $val = $bytes / (1024 ** $pow);
    return round($val, $pow === 0 ? 0 : 2) . ' ' . $units[$pow];
}

/**
 * Formats seconds into mm:ss or hh:mm:ss.
 */
function formatDuration(int $seconds): string
{
    if ($seconds <= 0) {
        return '0s';
    }
    $mins = intdiv($seconds, 60);
    $secs = $seconds % 60;
    if ($mins >= 60) {
        $hrs = intdiv($mins, 60);
        $mins %= 60;
        return sprintf('%dh %02dm %02ds', $hrs, $mins, $secs);
    }
    return sprintf('%dm %02ds', $mins, $secs);
}

/**
 * Securely handles a PDF upload into organized category/course folders.
 *
 * @param array  $file       Entry from $_FILES
 * @param string $category   'materials' or 'question_papers'
 * @param string $courseCode Course code used to organize subfolders (e.g., BCA)
 *
 * @return array{success:bool, file_name?:string, file_path?:string, file_size?:int, error?:string}
 */
function handlePdfUpload(array $file, string $category, string $courseCode): array
{
    if (!isset($file['error']) || is_array($file['error'])) {
        return ['success' => false, 'error' => 'Invalid file upload parameters.'];
    }

    switch ($file['error']) {
        case UPLOAD_ERR_OK:
            break;
        case UPLOAD_ERR_NO_FILE:
            return ['success' => false, 'error' => 'Please select a PDF file to upload.'];
        case UPLOAD_ERR_INI_SIZE:
        case UPLOAD_ERR_FORM_SIZE:
            return ['success' => false, 'error' => 'Uploaded file exceeds the maximum allowed size (25 MB).'];
        default:
            return ['success' => false, 'error' => 'File upload failed with error code ' . (int)$file['error'] . '.'];
    }

    if (empty($file['tmp_name']) || !is_uploaded_file($file['tmp_name'])) {
        return ['success' => false, 'error' => 'Upload verification failed.'];
    }

    $fileSize = (int)($file['size'] ?? 0);
    if ($fileSize <= 0 || $fileSize > MAX_PDF_SIZE_BYTES) {
        return ['success' => false, 'error' => 'PDF size must be between 1 byte and 25 MB.'];
    }

    $originalName = (string)($file['name'] ?? 'document.pdf');
    $ext = strtolower(pathinfo($originalName, PATHINFO_EXTENSION));
    if (!in_array($ext, ALLOWED_PDF_EXTENSIONS, true)) {
        return ['success' => false, 'error' => 'Only PDF (.pdf) files are permitted.'];
    }

    // Verify MIME type using finfo
    $finfo = new finfo(FILEINFO_MIME_TYPE);
    $mime = $finfo->file($file['tmp_name']);
    if ($mime === false || !in_array($mime, ALLOWED_PDF_MIMES, true)) {
        return ['success' => false, 'error' => 'Invalid file content: uploaded file is not a valid PDF document.'];
    }

    // Verify PDF magic header (%PDF-)
    $handle = fopen($file['tmp_name'], 'rb');
    $header = $handle ? fread($handle, 5) : '';
    if ($handle) {
        fclose($handle);
    }
    if ($header !== '%PDF-') {
        return ['success' => false, 'error' => 'File signature check failed: missing %PDF- header.'];
    }

    // Sanitize category and course subfolder
    $allowedCategories = ['materials', 'question_papers'];
    if (!in_array($category, $allowedCategories, true)) {
        $category = 'materials';
    }

    $courseSlug = strtolower(preg_replace('/[^a-zA-Z0-9_-]/', '', $courseCode) ?: 'general');
    $targetDir = UPLOAD_ROOT . DIRECTORY_SEPARATOR . $category . DIRECTORY_SEPARATOR . $courseSlug;

    if (!is_dir($targetDir) && !mkdir($targetDir, 0775, true)) {
        return ['success' => false, 'error' => 'Unable to create target upload folder.'];
    }

    // Build safe unique filename
    $baseName = pathinfo($originalName, PATHINFO_FILENAME);
    $safeBase = strtolower(trim(preg_replace('/[^a-zA-Z0-9_-]+/', '_', $baseName), '_'));
    if ($safeBase === '') {
        $safeBase = 'document';
    }
    $safeBase = substr($safeBase, 0, 80);
    $uniqueName = $safeBase . '_' . date('Ymd_His') . '_' . bin2hex(random_bytes(4)) . '.pdf';

    $destination = $targetDir . DIRECTORY_SEPARATOR . $uniqueName;
    if (!move_uploaded_file($file['tmp_name'], $destination)) {
        return ['success' => false, 'error' => 'Failed to move uploaded PDF into storage.'];
    }

    $relativePath = 'uploads/' . $category . '/' . $courseSlug . '/' . $uniqueName;

    return [
        'success'   => true,
        'file_name' => $uniqueName,
        'file_path' => $relativePath,
        'file_size' => $fileSize,
    ];
}

/**
 * Safely deletes a previously uploaded file inside UPLOAD_ROOT.
 */
function deleteUploadedFile(?string $relativePath): void
{
    if (empty($relativePath)) {
        return;
    }
    $normalized = str_replace(['/', '\\'], DIRECTORY_SEPARATOR, ltrim($relativePath, '/\\'));
    $fullPath = ROOT_PATH . DIRECTORY_SEPARATOR . $normalized;
    $realUploadRoot = realpath(UPLOAD_ROOT);
    $realTarget = realpath($fullPath);

    if ($realUploadRoot !== false && $realTarget !== false) {
        if (str_starts_with($realTarget, $realUploadRoot . DIRECTORY_SEPARATOR) && is_file($realTarget)) {
            @unlink($realTarget);
        }
    }
}

/**
 * Resolves and validates an uploaded file path inside UPLOAD_ROOT.
 */
function resolveSafeUploadPath(?string $relativePath): ?string
{
    if (empty($relativePath)) {
        return null;
    }
    $normalized = str_replace(['/', '\\'], DIRECTORY_SEPARATOR, ltrim($relativePath, '/\\'));
    $fullPath = ROOT_PATH . DIRECTORY_SEPARATOR . $normalized;
    $realUploadRoot = realpath(UPLOAD_ROOT);
    $realTarget = realpath($fullPath);

    if ($realUploadRoot !== false && $realTarget !== false) {
        if (str_starts_with($realTarget, $realUploadRoot . DIRECTORY_SEPARATOR) && is_file($realTarget)) {
            return $realTarget;
        }
    }
    return null;
}

/**
 * Builds pagination metadata and SQL LIMIT/OFFSET values.
 */
function buildPagination(int $totalRows, int $currentPage, int $perPage = ITEMS_PER_PAGE): array
{
    $totalPages = max(1, (int)ceil($totalRows / $perPage));
    $page = max(1, min($currentPage, $totalPages));
    $offset = ($page - 1) * $perPage;

    return [
        'total_rows'   => $totalRows,
        'total_pages'  => $totalPages,
        'current_page' => $page,
        'per_page'     => $perPage,
        'offset'       => $offset,
    ];
}

/**
 * Renders Bootstrap 5 pagination links preserving current query filters.
 */
function renderPagination(array $pagination, array $queryParams = []): string
{
    if ($pagination['total_pages'] <= 1) {
        return '';
    }

    unset($queryParams['page']);
    $buildUrl = static function (int $pageNum) use ($queryParams): string {
        $params = array_merge($queryParams, ['page' => $pageNum]);
        return '?' . http_build_query($params);
    };

    $curr = $pagination['current_page'];
    $last = $pagination['total_pages'];

    $html = '<nav aria-label="Page navigation"><ul class="pagination pagination-sm mb-0">';
    $prevDisabled = $curr <= 1 ? ' disabled' : '';
    $html .= '<li class="page-item' . $prevDisabled . '"><a class="page-link" href="' . e($buildUrl(max(1, $curr - 1))) . '">&laquo;</a></li>';

    $start = max(1, $curr - 2);
    $end = min($last, $curr + 2);
    for ($i = $start; $i <= $end; $i++) {
        $active = $i === $curr ? ' active' : '';
        $html .= '<li class="page-item' . $active . '"><a class="page-link" href="' . e($buildUrl($i)) . '">' . $i . '</a></li>';
    }

    $nextDisabled = $curr >= $last ? ' disabled' : '';
    $html .= '<li class="page-item' . $nextDisabled . '"><a class="page-link" href="' . e($buildUrl(min($last, $curr + 1))) . '">&raquo;</a></li>';
    $html .= '</ul></nav>';

    return $html;
}

/**
 * Maps status/type strings to consistent Bootstrap badge classes.
 */
function badgeClass(string $value): string
{
    return match (strtolower(trim($value))) {
        'active', 'published', 'passed', 'easy'     => 'badge-dm-success',
        'pending', 'draft', 'medium', 'exam'        => 'badge-dm-warning',
        'inactive', 'suspended', 'failed', 'urgent', 'hard' => 'badge-dm-danger',
        'archived'                                  => 'badge-dm-secondary',
        'material', 'quiz', 'lecture notes'         => 'badge-dm-teal',
        default                                     => 'badge-dm-info',
    };
}

