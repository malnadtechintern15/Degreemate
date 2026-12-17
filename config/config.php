<?php
/**
 * DegreeMate - Global Application Configuration
 */

declare(strict_types=1);

define('APP_NAME', 'DegreeMate');
define('APP_TAGLINE', 'Study Materials Hub');
define('APP_VERSION', '1.0.0');

// Base paths
define('ROOT_PATH', dirname(__DIR__));
define('UPLOAD_ROOT', ROOT_PATH . DIRECTORY_SEPARATOR . 'uploads');
define('MATERIALS_UPLOAD_DIR', UPLOAD_ROOT . DIRECTORY_SEPARATOR . 'materials');
define('PAPERS_UPLOAD_DIR', UPLOAD_ROOT . DIRECTORY_SEPARATOR . 'question_papers');

// Upload constraints
define('MAX_PDF_SIZE_BYTES', 25 * 1024 * 1024); // 25 MB
define('ALLOWED_PDF_EXTENSIONS', ['pdf']);
define('ALLOWED_PDF_MIMES', ['application/pdf', 'application/x-pdf']);

// Pagination
define('ITEMS_PER_PAGE', 10);

// Session security configuration
define('SESSION_LIFETIME_SECONDS', 7200); // 2 hours inactivity timeout

// Database credentials (XAMPP default)
define('DB_HOST', '127.0.0.1');
define('DB_PORT', '3306');
define('DB_NAME', 'degreemate_db');
define('DB_USER', 'root');
define('DB_PASS', '');
define('DB_CHARSET', 'utf8mb4');

// Timezone
date_default_timezone_set('Asia/Kolkata');

