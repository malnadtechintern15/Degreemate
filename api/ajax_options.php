<?php
/**
 * DegreeMate - Authenticated AJAX Endpoint for Dependent Dropdowns
 */

declare(strict_types=1);

require_once __DIR__ . '/../includes/auth.php';

header('Content-Type: application/json; charset=utf-8');

if (!isAdminLoggedIn()) {
    http_response_code(401);
    echo json_encode(['error' => 'Unauthorized']);
    exit;
}

$pdo = getDB();
$action = (string)($_GET['action'] ?? '');

try {
    if ($action === 'semesters') {
        $courseId = (int)($_GET['course_id'] ?? 0);
        if ($courseId <= 0) {
            echo json_encode(['items' => []]);
            exit;
        }
        $stmt = $pdo->prepare('SELECT id, semester_number, semester_name FROM semesters WHERE course_id = ? ORDER BY semester_number ASC');
        $stmt->execute([$courseId]);
        echo json_encode(['items' => $stmt->fetchAll()]);
        exit;
    }

    if ($action === 'subjects') {
        $courseId = (int)($_GET['course_id'] ?? 0);
        $semesterId = (int)($_GET['semester_id'] ?? 0);
        if ($courseId <= 0 || $semesterId <= 0) {
            echo json_encode(['items' => []]);
            exit;
        }
        $stmt = $pdo->prepare('SELECT id, subject_code, subject_name FROM subjects WHERE course_id = ? AND semester_id = ? ORDER BY subject_code ASC');
        $stmt->execute([$courseId, $semesterId]);
        echo json_encode(['items' => $stmt->fetchAll()]);
        exit;
    }

    if ($action === 'bookmark_items') {
        $itemType = (string)($_GET['item_type'] ?? '');
        $items = [];

        switch ($itemType) {
            case 'material':
                $stmt = $pdo->query('SELECT m.id, CONCAT(c.course_code, " - ", m.title) AS label FROM study_materials m JOIN courses c ON c.id = m.course_id ORDER BY m.id DESC');
                $items = $stmt->fetchAll();
                break;
            case 'question_paper':
                $stmt = $pdo->query('SELECT q.id, CONCAT(c.course_code, " (", q.exam_year, ") - ", q.title) AS label FROM question_papers q JOIN courses c ON c.id = q.course_id ORDER BY q.id DESC');
                $items = $stmt->fetchAll();
                break;
            case 'important_qa':
                $stmt = $pdo->query('SELECT qa.id, CONCAT(c.course_code, " - ", LEFT(qa.question, 75)) AS label FROM important_qa qa JOIN courses c ON c.id = qa.course_id ORDER BY qa.id DESC');
                $items = $stmt->fetchAll();
                break;
            case 'quiz':
                $stmt = $pdo->query('SELECT z.id, CONCAT(c.course_code, " - ", z.title) AS label FROM quizzes z JOIN courses c ON c.id = z.course_id ORDER BY z.id DESC');
                $items = $stmt->fetchAll();
                break;
        }

        echo json_encode(['items' => $items]);
        exit;
    }

    http_response_code(400);
    echo json_encode(['error' => 'Invalid action']);
} catch (Throwable $e) {
    error_log('AJAX Options Error: ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Server error']);
}

