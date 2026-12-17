<?php
/**
 * DegreeMate - Secure PDF Viewer / Downloader
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';
requireAdminLogin();

$pdo = getDB();
$type = (string)($_GET['type'] ?? '');
$id = (int)($_GET['id'] ?? 0);
$download = isset($_GET['download']) && $_GET['download'] === '1';

if ($id <= 0 || !in_array($type, ['material', 'question_paper'], true)) {
    http_response_code(400);
    exit('Invalid document request.');
}

if ($type === 'material') {
    $stmt = $pdo->prepare('SELECT title, file_name, file_path FROM study_materials WHERE id = ?');
} else {
    $stmt = $pdo->prepare('SELECT title, file_name, file_path FROM question_papers WHERE id = ?');
}
$stmt->execute([$id]);
$record = $stmt->fetch();

if (!$record) {
    http_response_code(404);
    exit('Document record not found.');
}

$fullPath = resolveSafeUploadPath($record['file_path']);
if ($fullPath === null) {
    http_response_code(404);
    exit('PDF file is missing on server.');
}

$safeFileName = preg_replace('/[^a-zA-Z0-9._-]/', '_', (string)$record['file_name']) ?: 'document.pdf';
$disposition = $download ? 'attachment' : 'inline';

header('Content-Type: application/pdf');
header('Content-Disposition: ' . $disposition . '; filename="' . $safeFileName . '"');
header('Content-Length: ' . filesize($fullPath));
header('X-Content-Type-Options: nosniff');
header('Cache-Control: private, max-age=0, must-revalidate');

readfile($fullPath);
exit;
