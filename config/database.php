<?php
/**
 * DegreeMate - PDO Database Connection
 */

declare(strict_types=1);

require_once __DIR__ . '/config.php';

/**
 * Returns a shared PDO instance configured with strict error handling
 * and native prepared statements.
 */
function getDB(): PDO
{
    static $pdo = null;

    if ($pdo instanceof PDO) {
        return $pdo;
    }

    $dsn = sprintf(
        'mysql:host=%s;port=%s;dbname=%s;charset=%s',
        DB_HOST,
        DB_PORT,
        DB_NAME,
        DB_CHARSET
    );

    $options = [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES   => false,
    ];

    try {
        $pdo = new PDO($dsn, DB_USER, DB_PASS, $options);
    } catch (PDOException $e) {
        error_log('Database Connection Error: ' . $e->getMessage());
        http_response_code(500);
        exit(
            '<div style="font-family:system-ui,sans-serif;max-width:560px;margin:60px auto;padding:28px;border:1px solid #cbd5e1;border-radius:12px;background:#fff;">' .
            '<h2 style="color:#0f766e;margin-top:0;">Database Connection Failed</h2>' .
            '<p style="color:#334155;">Unable to connect to MySQL database <code>' . htmlspecialchars(DB_NAME, ENT_QUOTES, 'UTF-8') . '</code>.</p>' .
            '<p style="color:#64748b;font-size:14px;">Please ensure XAMPP MySQL is running and you have imported <code>database/degreemate.sql</code> via phpMyAdmin or MySQL CLI.</p>' .
            '</div>'
        );
    }

    return $pdo;
}

