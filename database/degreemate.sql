-- ============================================================================
-- DegreeMate – Study Materials Hub
-- Complete MySQL Database Schema & Seed Data
-- Compatible with MySQL 8.0+ / MariaDB 10.4+ (XAMPP)
-- ============================================================================

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
SET time_zone = "+00:00";
SET NAMES utf8mb4;

CREATE DATABASE IF NOT EXISTS `degreemate_db`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `degreemate_db`;

-- Drop tables in reverse dependency order for clean re-import
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS `quiz_results`;
DROP TABLE IF EXISTS `bookmarks`;
DROP TABLE IF EXISTS `notifications`;
DROP TABLE IF EXISTS `students`;
DROP TABLE IF EXISTS `quiz_questions`;
DROP TABLE IF EXISTS `quizzes`;
DROP TABLE IF EXISTS `important_qa`;
DROP TABLE IF EXISTS `question_papers`;
DROP TABLE IF EXISTS `study_materials`;
DROP TABLE IF EXISTS `subjects`;
DROP TABLE IF EXISTS `semesters`;
DROP TABLE IF EXISTS `courses`;
DROP TABLE IF EXISTS `admins`;
SET FOREIGN_KEY_CHECKS = 1;

-- ----------------------------------------------------------------------------
-- 1. Admins Table
-- ----------------------------------------------------------------------------
CREATE TABLE `admins` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `full_name` VARCHAR(100) NOT NULL,
  `username` VARCHAR(60) NOT NULL,
  `email` VARCHAR(120) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `role` ENUM('Super Admin', 'Content Admin') NOT NULL DEFAULT 'Super Admin',
  `status` ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
  `last_login` DATETIME NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_admins_username` (`username`),
  UNIQUE KEY `uq_admins_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 2. Courses Table
-- ----------------------------------------------------------------------------
CREATE TABLE `courses` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `course_code` VARCHAR(20) NOT NULL,
  `course_name` VARCHAR(150) NOT NULL,
  `description` TEXT NULL,
  `duration_years` TINYINT UNSIGNED NOT NULL DEFAULT 3,
  `total_semesters` TINYINT UNSIGNED NOT NULL DEFAULT 6,
  `status` ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_courses_code` (`course_code`),
  KEY `idx_courses_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 3. Semesters Table
-- ----------------------------------------------------------------------------
CREATE TABLE `semesters` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `course_id` INT UNSIGNED NOT NULL,
  `semester_number` TINYINT UNSIGNED NOT NULL,
  `semester_name` VARCHAR(60) NOT NULL,
  `description` VARCHAR(255) NULL,
  `status` ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_course_semester` (`course_id`, `semester_number`),
  KEY `idx_semesters_status` (`status`),
  CONSTRAINT `fk_semesters_course` FOREIGN KEY (`course_id`) REFERENCES `courses` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 4. Subjects Table
-- ----------------------------------------------------------------------------
CREATE TABLE `subjects` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `course_id` INT UNSIGNED NOT NULL,
  `semester_id` INT UNSIGNED NOT NULL,
  `subject_code` VARCHAR(30) NOT NULL,
  `subject_name` VARCHAR(150) NOT NULL,
  `credits` TINYINT UNSIGNED NOT NULL DEFAULT 4,
  `description` TEXT NULL,
  `status` ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_subject_code_course` (`course_id`, `subject_code`),
  KEY `idx_subjects_semester` (`semester_id`),
  KEY `idx_subjects_status` (`status`),
  CONSTRAINT `fk_subjects_course` FOREIGN KEY (`course_id`) REFERENCES `courses` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_subjects_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 5. Study Materials Table
-- ----------------------------------------------------------------------------
CREATE TABLE `study_materials` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `course_id` INT UNSIGNED NOT NULL,
  `semester_id` INT UNSIGNED NOT NULL,
  `subject_id` INT UNSIGNED NOT NULL,
  `title` VARCHAR(200) NOT NULL,
  `description` TEXT NULL,
  `material_type` ENUM('Lecture Notes', 'Syllabus', 'Lab Manual', 'E-Book', 'Reference Guide') NOT NULL DEFAULT 'Lecture Notes',
  `file_name` VARCHAR(255) NOT NULL,
  `file_path` VARCHAR(500) NOT NULL,
  `file_size` INT UNSIGNED NOT NULL DEFAULT 0,
  `download_count` INT UNSIGNED NOT NULL DEFAULT 0,
  `uploaded_by` INT UNSIGNED NULL DEFAULT NULL,
  `status` ENUM('Published', 'Draft', 'Archived') NOT NULL DEFAULT 'Published',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_materials_course_sem_sub` (`course_id`, `semester_id`, `subject_id`),
  KEY `idx_materials_type` (`material_type`),
  KEY `idx_materials_status` (`status`),
  CONSTRAINT `fk_materials_course` FOREIGN KEY (`course_id`) REFERENCES `courses` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_materials_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_materials_subject` FOREIGN KEY (`subject_id`) REFERENCES `subjects` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_materials_admin` FOREIGN KEY (`uploaded_by`) REFERENCES `admins` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 6. Previous Year Question Papers Table
-- ----------------------------------------------------------------------------
CREATE TABLE `question_papers` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `course_id` INT UNSIGNED NOT NULL,
  `semester_id` INT UNSIGNED NOT NULL,
  `subject_id` INT UNSIGNED NOT NULL,
  `title` VARCHAR(200) NOT NULL,
  `exam_year` YEAR NOT NULL,
  `exam_session` ENUM('May/June', 'Nov/Dec', 'April/May', 'Supplementary', 'Model Paper') NOT NULL DEFAULT 'May/June',
  `university_name` VARCHAR(150) NULL,
  `file_name` VARCHAR(255) NOT NULL,
  `file_path` VARCHAR(500) NOT NULL,
  `file_size` INT UNSIGNED NOT NULL DEFAULT 0,
  `download_count` INT UNSIGNED NOT NULL DEFAULT 0,
  `uploaded_by` INT UNSIGNED NULL DEFAULT NULL,
  `status` ENUM('Published', 'Draft') NOT NULL DEFAULT 'Published',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_qp_course_sem_sub` (`course_id`, `semester_id`, `subject_id`),
  KEY `idx_qp_year` (`exam_year`),
  KEY `idx_qp_status` (`status`),
  CONSTRAINT `fk_qp_course` FOREIGN KEY (`course_id`) REFERENCES `courses` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_qp_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_qp_subject` FOREIGN KEY (`subject_id`) REFERENCES `subjects` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_qp_admin` FOREIGN KEY (`uploaded_by`) REFERENCES `admins` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 7. Important Questions and Answers Table
-- ----------------------------------------------------------------------------
CREATE TABLE `important_qa` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `course_id` INT UNSIGNED NOT NULL,
  `semester_id` INT UNSIGNED NOT NULL,
  `subject_id` INT UNSIGNED NOT NULL,
  `unit_name` VARCHAR(100) NULL,
  `question` TEXT NOT NULL,
  `answer` LONGTEXT NOT NULL,
  `marks_weightage` TINYINT UNSIGNED NOT NULL DEFAULT 5,
  `difficulty` ENUM('Easy', 'Medium', 'Hard') NOT NULL DEFAULT 'Medium',
  `is_frequently_asked` TINYINT(1) NOT NULL DEFAULT 1,
  `status` ENUM('Published', 'Draft') NOT NULL DEFAULT 'Published',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_qa_course_sem_sub` (`course_id`, `semester_id`, `subject_id`),
  KEY `idx_qa_difficulty` (`difficulty`),
  KEY `idx_qa_status` (`status`),
  CONSTRAINT `fk_qa_course` FOREIGN KEY (`course_id`) REFERENCES `courses` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_qa_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_qa_subject` FOREIGN KEY (`subject_id`) REFERENCES `subjects` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 8. Quizzes Table
-- ----------------------------------------------------------------------------
CREATE TABLE `quizzes` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `course_id` INT UNSIGNED NOT NULL,
  `semester_id` INT UNSIGNED NOT NULL,
  `subject_id` INT UNSIGNED NOT NULL,
  `title` VARCHAR(200) NOT NULL,
  `description` TEXT NULL,
  `duration_minutes` SMALLINT UNSIGNED NOT NULL DEFAULT 20,
  `total_marks` SMALLINT UNSIGNED NOT NULL DEFAULT 10,
  `passing_marks` SMALLINT UNSIGNED NOT NULL DEFAULT 4,
  `difficulty` ENUM('Easy', 'Medium', 'Hard') NOT NULL DEFAULT 'Medium',
  `status` ENUM('Published', 'Draft', 'Archived') NOT NULL DEFAULT 'Published',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_quizzes_course_sem_sub` (`course_id`, `semester_id`, `subject_id`),
  KEY `idx_quizzes_status` (`status`),
  CONSTRAINT `fk_quizzes_course` FOREIGN KEY (`course_id`) REFERENCES `courses` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_quizzes_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_quizzes_subject` FOREIGN KEY (`subject_id`) REFERENCES `subjects` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 9. Quiz Questions (MCQs & Answer Keys) Table
-- ----------------------------------------------------------------------------
CREATE TABLE `quiz_questions` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `quiz_id` INT UNSIGNED NOT NULL,
  `question_text` TEXT NOT NULL,
  `option_a` VARCHAR(500) NOT NULL,
  `option_b` VARCHAR(500) NOT NULL,
  `option_c` VARCHAR(500) NOT NULL,
  `option_d` VARCHAR(500) NOT NULL,
  `correct_option` ENUM('A', 'B', 'C', 'D') NOT NULL,
  `explanation` TEXT NULL,
  `marks` TINYINT UNSIGNED NOT NULL DEFAULT 1,
  `question_order` SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_qq_quiz` (`quiz_id`),
  CONSTRAINT `fk_qq_quiz` FOREIGN KEY (`quiz_id`) REFERENCES `quizzes` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 10. Students Table
-- ----------------------------------------------------------------------------
CREATE TABLE `students` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `full_name` VARCHAR(120) NOT NULL,
  `email` VARCHAR(150) NOT NULL,
  `phone` VARCHAR(20) NULL,
  `roll_number` VARCHAR(40) NOT NULL,
  `course_id` INT UNSIGNED NOT NULL,
  `semester_id` INT UNSIGNED NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `status` ENUM('Active', 'Suspended', 'Pending') NOT NULL DEFAULT 'Active',
  `last_active` DATETIME NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_students_email` (`email`),
  UNIQUE KEY `uq_students_roll` (`roll_number`),
  KEY `idx_students_course_sem` (`course_id`, `semester_id`),
  KEY `idx_students_status` (`status`),
  CONSTRAINT `fk_students_course` FOREIGN KEY (`course_id`) REFERENCES `courses` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_students_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 11. Notifications Table
-- ----------------------------------------------------------------------------
CREATE TABLE `notifications` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `title` VARCHAR(200) NOT NULL,
  `message` TEXT NOT NULL,
  `notification_type` ENUM('General', 'Exam', 'Material', 'Quiz', 'Urgent') NOT NULL DEFAULT 'General',
  `target_course_id` INT UNSIGNED NULL DEFAULT NULL,
  `target_semester_id` INT UNSIGNED NULL DEFAULT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `sent_by` INT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_notif_type` (`notification_type`),
  KEY `idx_notif_active` (`is_active`),
  CONSTRAINT `fk_notif_course` FOREIGN KEY (`target_course_id`) REFERENCES `courses` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_notif_semester` FOREIGN KEY (`target_semester_id`) REFERENCES `semesters` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_notif_admin` FOREIGN KEY (`sent_by`) REFERENCES `admins` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 12. Bookmarks Table
-- ----------------------------------------------------------------------------
CREATE TABLE `bookmarks` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `student_id` INT UNSIGNED NOT NULL,
  `item_type` ENUM('material', 'question_paper', 'important_qa', 'quiz') NOT NULL,
  `item_id` INT UNSIGNED NOT NULL,
  `notes` VARCHAR(255) NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_student_bookmark` (`student_id`, `item_type`, `item_id`),
  KEY `idx_bookmarks_type_item` (`item_type`, `item_id`),
  CONSTRAINT `fk_bookmarks_student` FOREIGN KEY (`student_id`) REFERENCES `students` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 13. Quiz Results Table
-- ----------------------------------------------------------------------------
CREATE TABLE `quiz_results` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `student_id` INT UNSIGNED NOT NULL,
  `quiz_id` INT UNSIGNED NOT NULL,
  `total_questions` SMALLINT UNSIGNED NOT NULL,
  `correct_answers` SMALLINT UNSIGNED NOT NULL,
  `wrong_answers` SMALLINT UNSIGNED NOT NULL,
  `score` DECIMAL(6,2) NOT NULL,
  `total_marks` DECIMAL(6,2) NOT NULL,
  `percentage` DECIMAL(5,2) NOT NULL,
  `time_taken_seconds` INT UNSIGNED NOT NULL DEFAULT 0,
  `status` ENUM('Passed', 'Failed') NOT NULL DEFAULT 'Passed',
  `attempted_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_qr_student` (`student_id`),
  KEY `idx_qr_quiz` (`quiz_id`),
  KEY `idx_qr_status` (`status`),
  CONSTRAINT `fk_qr_student` FOREIGN KEY (`student_id`) REFERENCES `students` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_qr_quiz` FOREIGN KEY (`quiz_id`) REFERENCES `quizzes` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- SEED DATA
-- ============================================================================

-- Default Admin Account (Username: admin | Password: Admin@123)
INSERT INTO `admins` (`id`, `full_name`, `username`, `email`, `password_hash`, `role`, `status`) VALUES
(1, 'Dr. Ananya Sharma', 'admin', 'admin@degreemate.edu', '$2y$10$qsn7dW8QXrjCv45EpRK5QOpVi6Cyi055WamJl5iuBJk9bDsYeHEHS', 'Super Admin', 'Active');

-- Courses (BCA, B.Com, BBA, BA, B.Sc)
INSERT INTO `courses` (`id`, `course_code`, `course_name`, `description`, `duration_years`, `total_semesters`, `status`) VALUES
(1, 'BCA', 'Bachelor of Computer Applications', 'Undergraduate program in computer applications, software engineering, database systems, and web technologies.', 3, 6, 'Active'),
(2, 'BCOM', 'Bachelor of Commerce (B.Com)', 'Undergraduate program in accounting, corporate finance, taxation, auditing, and commercial law.', 3, 6, 'Active'),
(3, 'BBA', 'Bachelor of Business Administration', 'Undergraduate program in business management, marketing, human resources, and organizational leadership.', 3, 6, 'Active'),
(4, 'BA', 'Bachelor of Arts', 'Undergraduate liberal arts program covering English literature, economics, political science, and psychology.', 3, 6, 'Active'),
(5, 'BSC', 'Bachelor of Science (B.Sc)', 'Undergraduate science program covering mathematics, physics, chemistry, and computational sciences.', 3, 6, 'Active');

-- Semesters (Semesters 1–6 for all 5 courses = 30 semesters)
INSERT INTO `semesters` (`id`, `course_id`, `semester_number`, `semester_name`, `description`, `status`) VALUES
-- BCA (1..6)
(1, 1, 1, 'Semester 1', 'Foundation of Computing & C Programming', 'Active'),
(2, 1, 2, 'Semester 2', 'Data Structures & Object-Oriented Programming', 'Active'),
(3, 1, 3, 'Semester 3', 'Database Management & Operating Systems', 'Active'),
(4, 1, 4, 'Semester 4', 'Web Technologies & Java Programming', 'Active'),
(5, 1, 5, 'Semester 5', 'Software Engineering & Computer Networks', 'Active'),
(6, 1, 6, 'Semester 6', 'Cloud Computing & Capstone Project', 'Active'),
-- BCOM (7..12)
(7, 2, 1, 'Semester 1', 'Financial Accounting & Business Organization', 'Active'),
(8, 2, 2, 'Semester 2', 'Corporate Accounting & Business Economics', 'Active'),
(9, 2, 3, 'Semester 3', 'Cost Accounting & Business Law', 'Active'),
(10, 2, 4, 'Semester 4', 'Income Tax & Auditing', 'Active'),
(11, 2, 5, 'Semester 5', 'Financial Management & GST', 'Active'),
(12, 2, 6, 'Semester 6', 'International Finance & E-Commerce', 'Active'),
-- BBA (13..18)
(13, 3, 1, 'Semester 1', 'Principles of Management & Microeconomics', 'Active'),
(14, 3, 2, 'Semester 2', 'Organizational Behavior & Business Statistics', 'Active'),
(15, 3, 3, 'Semester 3', 'Marketing Management & Human Resources', 'Active'),
(16, 3, 4, 'Semester 4', 'Operations Management & Business Research', 'Active'),
(17, 3, 5, 'Semester 5', 'Strategic Management & Entrepreneurship', 'Active'),
(18, 3, 6, 'Semester 6', 'Business Ethics & International Business', 'Active'),
-- BA (19..24)
(19, 4, 1, 'Semester 1', 'Classical Literature & Political Theory', 'Active'),
(20, 4, 2, 'Semester 2', 'Modern English Prose & Microeconomics', 'Active'),
(21, 4, 3, 'Semester 3', 'Indian Economy & Comparative Politics', 'Active'),
(22, 4, 4, 'Semester 4', 'Sociology & Developmental Psychology', 'Active'),
(23, 4, 5, 'Semester 5', 'Literary Criticism & Public Administration', 'Active'),
(24, 4, 6, 'Semester 6', 'Research Methodology & World History', 'Active'),
-- BSC (25..30)
(25, 5, 1, 'Semester 1', 'Calculus & Classical Mechanics', 'Active'),
(26, 5, 2, 'Semester 2', 'Linear Algebra & Electromagnetism', 'Active'),
(27, 5, 3, 'Semester 3', 'Differential Equations & Organic Chemistry', 'Active'),
(28, 5, 4, 'Semester 4', 'Quantum Physics & Physical Chemistry', 'Active'),
(29, 5, 5, 'Semester 5', 'Numerical Analysis & Thermodynamics', 'Active'),
(30, 5, 6, 'Semester 6', 'Applied Statistics & Solid State Physics', 'Active');

-- Subjects
INSERT INTO `subjects` (`id`, `course_id`, `semester_id`, `subject_code`, `subject_name`, `credits`, `description`, `status`) VALUES
(1, 1, 1, 'BCA101', 'Programming in C', 4, 'Fundamentals of structured programming, pointers, arrays, and file handling in C.', 'Active'),
(2, 1, 2, 'BCA201', 'Data Structures & Algorithms', 4, 'Stacks, queues, linked lists, trees, graphs, sorting, and searching.', 'Active'),
(3, 1, 3, 'BCA301', 'Database Management Systems', 4, 'ER modeling, relational algebra, SQL, normalization, and transactions.', 'Active'),
(4, 1, 4, 'BCA401', 'Web Technologies (PHP & JS)', 4, 'HTML5, CSS3, Bootstrap, JavaScript, PHP, and MySQL web development.', 'Active'),
(5, 2, 7, 'BCOM101', 'Financial Accounting I', 4, 'Journal entries, ledgers, trial balance, depreciation, and final accounts.', 'Active'),
(6, 2, 9, 'BCOM301', 'Cost & Management Accounting', 4, 'Cost sheets, marginal costing, budgetary control, and variance analysis.', 'Active'),
(7, 3, 13, 'BBA101', 'Principles of Management', 4, 'Planning, organizing, staffing, directing, and controlling in modern enterprises.', 'Active'),
(8, 3, 15, 'BBA301', 'Marketing Management', 4, 'Consumer behavior, segmentation, 4Ps of marketing, and digital branding.', 'Active'),
(9, 4, 19, 'BA101', 'English Literature & Grammar', 4, 'Poetry, drama, prose analysis, and academic composition.', 'Active'),
(10, 4, 21, 'BA301', 'Macroeconomics & Public Policy', 4, 'National income, fiscal policy, monetary systems, and inflation.', 'Active'),
(11, 5, 25, 'BSC101', 'Differential & Integral Calculus', 4, 'Limits, continuity, partial derivatives, and multiple integrals.', 'Active'),
(12, 5, 26, 'BSC201', 'Electromagnetism & Optics', 4, 'Maxwell equations, Gauss law, interference, diffraction, and polarization.', 'Active');

-- Study Materials (referencing valid sample PDFs in uploads/materials/)
INSERT INTO `study_materials` (`id`, `course_id`, `semester_id`, `subject_id`, `title`, `description`, `material_type`, `file_name`, `file_path`, `file_size`, `download_count`, `uploaded_by`, `status`) VALUES
(1, 1, 1, 1, 'C Programming Complete Unit 1-5 Notes', 'Comprehensive lecture notes covering pointers, structures, and dynamic memory allocation.', 'Lecture Notes', 'bca_c_programming_notes.pdf', 'uploads/materials/bca/bca_c_programming_notes.pdf', 14820, 142, 1, 'Published'),
(2, 1, 3, 3, 'DBMS Normalization & SQL Cheat Sheet', 'Detailed notes on 1NF, 2NF, 3NF, BCNF, and SQL join examples.', 'Reference Guide', 'bca_dbms_normalization_guide.pdf', 'uploads/materials/bca/bca_dbms_normalization_guide.pdf', 12450, 98, 1, 'Published'),
(3, 2, 7, 5, 'Financial Accounting Final Accounts Workbook', 'Step-by-step solved illustrations on Trading, P&L, and Balance Sheet.', 'Lecture Notes', 'bcom_financial_accounting_notes.pdf', 'uploads/materials/bcom/bcom_financial_accounting_notes.pdf', 13200, 76, 1, 'Published'),
(4, 3, 13, 7, 'Principles of Management Case Study Pack', 'Fayol 14 principles, Taylor scientific management, and real corporate cases.', 'E-Book', 'bba_principles_of_management.pdf', 'uploads/materials/bba/bba_principles_of_management.pdf', 11800, 64, 1, 'Published'),
(5, 4, 19, 9, 'English Literature Poetic Devices Handbook', 'Complete guide to literary devices, meter, and critical appreciation.', 'Reference Guide', 'ba_english_literature_handbook.pdf', 'uploads/materials/ba/ba_english_literature_handbook.pdf', 10940, 51, 1, 'Published'),
(6, 5, 25, 11, 'Calculus Formulas & Solved Theorems', 'Standard derivatives, integrals, Taylor series, and Cauchy mean value theorem.', 'Lecture Notes', 'bsc_calculus_formulas.pdf', 'uploads/materials/bsc/bsc_calculus_formulas.pdf', 12900, 89, 1, 'Published');

-- Previous Year Question Papers
INSERT INTO `question_papers` (`id`, `course_id`, `semester_id`, `subject_id`, `title`, `exam_year`, `exam_session`, `university_name`, `file_name`, `file_path`, `file_size`, `download_count`, `uploaded_by`, `status`) VALUES
(1, 1, 1, 1, 'Programming in C - University Question Paper 2025', 2025, 'May/June', 'Bangalore Central University', 'bca101_may_2025.pdf', 'uploads/question_papers/bca/bca101_may_2025.pdf', 11200, 115, 1, 'Published'),
(2, 1, 3, 3, 'DBMS End Semester Question Paper 2024', 2024, 'Nov/Dec', 'Bangalore Central University', 'bca301_nov_2024.pdf', 'uploads/question_papers/bca/bca301_nov_2024.pdf', 10850, 84, 1, 'Published'),
(3, 2, 7, 5, 'Financial Accounting I Question Paper 2025', 2025, 'May/June', 'Mumbai University', 'bcom101_may_2025.pdf', 'uploads/question_papers/bcom/bcom101_may_2025.pdf', 10400, 67, 1, 'Published'),
(4, 3, 15, 8, 'Marketing Management Question Paper 2024', 2024, 'Nov/Dec', 'Delhi University', 'bba301_nov_2024.pdf', 'uploads/question_papers/bba/bba301_nov_2024.pdf', 9980, 53, 1, 'Published'),
(5, 5, 25, 11, 'Differential & Integral Calculus Question Paper 2025', 2025, 'April/May', 'Pune University', 'bsc101_apr_2025.pdf', 'uploads/question_papers/bsc/bsc101_apr_2025.pdf', 11100, 72, 1, 'Published');

-- Important Questions & Answers
INSERT INTO `important_qa` (`id`, `course_id`, `semester_id`, `subject_id`, `unit_name`, `question`, `answer`, `marks_weightage`, `difficulty`, `is_frequently_asked`, `status`) VALUES
(1, 1, 1, 1, 'Unit 3: Pointers', 'Explain call by value vs call by reference in C with a swap example.', 'In Call by Value, a copy of the actual argument is passed to the function, so modifications inside the function do not affect the original variable. In Call by Reference, the memory address (pointer) is passed, allowing the function to modify the original variable directly using the dereference operator (*).', 10, 'Medium', 1, 'Published'),
(2, 1, 3, 3, 'Unit 2: Normalization', 'What is Boyce-Codd Normal Form (BCNF)? How does it differ from 3NF?', 'A relation is in BCNF if for every non-trivial functional dependency X -> Y, X is a superkey. While 3NF allows Y to be a prime attribute even if X is not a superkey, BCNF removes even those anomalies by requiring every determinant to be a candidate key.', 10, 'Hard', 1, 'Published'),
(3, 2, 7, 5, 'Unit 1: Accounting Principles', 'State the Golden Rules of Accounting with examples.', '1. Personal Account: Debit the receiver, Credit the giver. 2. Real Account: Debit what comes in, Credit what goes out. 3. Nominal Account: Debit all expenses and losses, Credit all incomes and gains.', 5, 'Easy', 1, 'Published'),
(4, 3, 13, 7, 'Unit 1: Management Basics', 'Differentiate between Henri Fayol and F.W. Taylor theories of management.', 'Taylor focused on shop-floor efficiency and scientific work measurement (bottom-up approach), whereas Fayol emphasized top-level administrative principles across all organizational functions (top-down approach).', 10, 'Medium', 1, 'Published'),
(5, 5, 25, 11, 'Unit 2: Differentiation', 'State and prove Rolle''s Theorem geometrically.', 'If a function f(x) is continuous on [a,b], differentiable on (a,b), and f(a) = f(b), then there exists at least one c in (a,b) such that f''(c) = 0. Geometrically, there is at least one point where the tangent is parallel to the x-axis.', 5, 'Medium', 1, 'Published');

-- Quizzes
INSERT INTO `quizzes` (`id`, `course_id`, `semester_id`, `subject_id`, `title`, `description`, `duration_minutes`, `total_marks`, `passing_marks`, `difficulty`, `status`) VALUES
(1, 1, 1, 1, 'C Programming Fundamentals Mastery Quiz', 'Test your understanding of pointers, loops, storage classes, and arrays in C.', 15, 5, 3, 'Medium', 'Published'),
(2, 1, 3, 3, 'DBMS & SQL Core Concepts Quiz', 'Practice MCQs on relational keys, SQL joins, ACID properties, and normalization.', 20, 4, 2, 'Medium', 'Published'),
(3, 2, 7, 5, 'Financial Accounting Basics Quiz', 'Check your grasp on golden rules, trial balance, and depreciation methods.', 15, 3, 2, 'Easy', 'Published'),
(4, 3, 15, 8, 'Marketing Mix & Branding Quiz', 'Assess knowledge on 4Ps, segmentation, positioning, and product life cycle.', 15, 3, 2, 'Easy', 'Published');

-- Quiz Questions (MCQs & Answer Keys)
INSERT INTO `quiz_questions` (`id`, `quiz_id`, `question_text`, `option_a`, `option_b`, `option_c`, `option_d`, `correct_option`, `explanation`, `marks`, `question_order`) VALUES
(1, 1, 'Which operator is used to access the value at the address stored in a pointer variable in C?', '& (Address-of)', '* (Dereference)', '-> (Arrow)', '% (Modulo)', 'B', 'The unary * operator dereferences a pointer to access the value stored at that memory address.', 1, 1),
(2, 1, 'What is the default storage class for local variables declared inside a function in C?', 'static', 'extern', 'auto', 'register', 'C', 'Local variables have automatic (auto) storage duration by default.', 1, 2),
(3, 1, 'Which header file is required for dynamic memory allocation functions like malloc() and free()?', '<stdio.h>', '<stdlib.h>', '<string.h>', '<math.h>', 'B', 'malloc(), calloc(), realloc(), and free() are declared in <stdlib.h>.', 1, 3),
(4, 1, 'In C, an array name without brackets represents:', 'The last element', 'Size of the array', 'Base address of the first element', 'Sum of elements', 'C', 'In most expressions, an array identifier decays to a pointer to its first element.', 1, 4),
(5, 1, 'Which loop in C guarantees at least one execution of the loop body?', 'for loop', 'while loop', 'do-while loop', 'nested if', 'C', 'do-while checks the condition after executing the loop body, ensuring at least one iteration.', 1, 5),

(6, 2, 'Which property of ACID ensures that a transaction is either completely executed or completely rolled back?', 'Consistency', 'Isolation', 'Atomicity', 'Durability', 'C', 'Atomicity guarantees all-or-nothing execution of database transactions.', 1, 1),
(7, 2, 'Which SQL clause is used to filter grouped rows created by GROUP BY?', 'WHERE', 'HAVING', 'ORDER BY', 'DISTINCT', 'B', 'WHERE filters rows before grouping, whereas HAVING filters aggregated groups.', 1, 2),
(8, 2, 'A relation is in 2NF if it is in 1NF and has no:', 'Transitive dependency', 'Partial dependency', 'Multivalued dependency', 'Join dependency', 'B', '2NF eliminates partial functional dependencies of non-prime attributes on a composite candidate key.', 1, 3),
(9, 2, 'Which key uniquely identifies each row in a table and cannot contain NULL values?', 'Foreign Key', 'Primary Key', 'Alternate Key', 'Super Key', 'B', 'A Primary Key enforces both uniqueness and NOT NULL constraints.', 1, 4),

(10, 3, 'Under the Golden Rules of Accounting, "Debit what comes in, Credit what goes out" applies to:', 'Personal Account', 'Real Account', 'Nominal Account', 'Suspense Account', 'B', 'Real accounts represent assets and properties.', 1, 1),
(11, 3, 'A Trial Balance is prepared primarily to check:', 'Net Profit', 'Arithmetical accuracy of ledger postings', 'Cash liquidity', 'Tax liability', 'B', 'Trial balance verifies that total debits equal total credits.', 1, 2),
(12, 3, 'Goodwill is classified under which category of assets?', 'Current Asset', 'Intangible Fixed Asset', 'Fictitious Asset', 'Liquid Asset', 'B', 'Goodwill has no physical form and provides long-term economic benefit.', 1, 3),

(13, 4, 'Which of the following is NOT one of McCarthy''s traditional 4 Ps of Marketing?', 'Product', 'Price', 'People', 'Promotion', 'C', 'The traditional 4 Ps are Product, Price, Place, and Promotion; People belongs to the extended 7 Ps.', 1, 1),
(14, 4, 'Dividing a broad market into smaller groups of consumers with similar needs is called:', 'Positioning', 'Market Segmentation', 'Branding', 'Skimming', 'B', 'Market segmentation groups customers based on shared demographic, geographic, or behavioral traits.', 1, 2),
(15, 4, 'In the Product Life Cycle, sales grow rapidly and profits begin to rise during the:', 'Introduction stage', 'Growth stage', 'Maturity stage', 'Decline stage', 'B', 'The Growth stage is characterized by rapid market acceptance and rising profits.', 1, 3);

-- Students (Default password for seeded students: Student@123)
INSERT INTO `students` (`id`, `full_name`, `email`, `phone`, `roll_number`, `course_id`, `semester_id`, `password_hash`, `status`, `last_active`) VALUES
(1, 'Aarav Patel', 'aarav.patel@student.edu', '+91 9876543210', 'BCA2025001', 1, 1, '$2y$10$p9V0rCCWFm63WBIjkyxojenhZy53guX3w/vHsrbrz1diDXWbYdjdG', 'Active', '2026-12-16 14:20:00'),
(2, 'Priya Nair', 'priya.nair@student.edu', '+91 9876543211', 'BCA2024014', 1, 3, '$2y$10$p9V0rCCWFm63WBIjkyxojenhZy53guX3w/vHsrbrz1diDXWbYdjdG', 'Active', '2026-12-17 09:15:00'),
(3, 	'Rohan Verma', 'rohan.verma@student.edu', '+91 9876543212', 'BCOM2025008', 2, 7, '$2y$10$p9V0rCCWFm63WBIjkyxojenhZy53guX3w/vHsrbrz1diDXWbYdjdG', 'Active', '2026-12-15 18:45:00'),
(4, 'Sneha Iyer', 'sneha.iyer@student.edu', '+91 9876543213', 'BBA2024022', 3, 15, '$2y$10$p9V0rCCWFm63WBIjkyxojenhZy53guX3w/vHsrbrz1diDXWbYdjdG', 'Active', '2026-12-16 11:30:00'),
(5, 'Kabir Malhotra', 'kabir.m@student.edu', '+91 9876543214', 'BA2025005', 4, 19, '$2y$10$p9V0rCCWFm63WBIjkyxojenhZy53guX3w/vHsrbrz1diDXWbYdjdG', 'Pending', NULL),
(6, 'Meera Krishnan', 'meera.k@student.edu', '+91 9876543215', 'BSC2025011', 5, 25, '$2y$10$p9V0rCCWFm63WBIjkyxojenhZy53guX3w/vHsrbrz1diDXWbYdjdG', 'Active', '2026-12-17 08:50:00');

-- Notifications
INSERT INTO `notifications` (`id`, `title`, `message`, `notification_type`, `target_course_id`, `target_semester_id`, `is_active`, `sent_by`) VALUES
(1, 'Semester Exam Timetable Released', 'End-semester theory examination schedules for BCA, B.Com, BBA, BA, and B.Sc have been uploaded. Download previous year papers for revision.', 'Exam', NULL, NULL, 1, 1),
(2, 'New BCA Sem 1 C Programming Notes Added', 'Complete Unit 1-5 lecture notes with solved pointer examples are now available in Study Materials.', 'Material', 1, 1, 1, 1),
(3, 'DBMS Practice Quiz Live Now', 'Attempt the DBMS & SQL Core Concepts Quiz to test your readiness before internals.', 'Quiz', 1, 3, 1, 1),
(4, 'B.Com Financial Accounting Workbook Uploaded', 'Updated solved final accounts illustrations are available under Semester 1 Study Materials.', 'Material', 2, 7, 1, 1);

-- Bookmarks
INSERT INTO `bookmarks` (`id`, `student_id`, `item_type`, `item_id`, `notes`) VALUES
(1, 1, 'material', 1, 'Revise pointers section before lab exam'),
(2, 1, 'question_paper', 1, '2025 paper has great 10-mark questions'),
(3, 2, 'material', 2, 'BCNF examples needed for assignment'),
(4, 2, 'important_qa', 2, 'Frequently asked 10 marks question'),
(5, 3, 'quiz', 3, 'Re-attempt before internal test'),
(6, 6, 'material', 6, 'Important calculus theorem proofs');

-- Quiz Results
INSERT INTO `quiz_results` (`id`, `student_id`, `quiz_id`, `total_questions`, `correct_answers`, `wrong_answers`, `score`, `total_marks`, `percentage`, `time_taken_seconds`, `status`, `attempted_at`) VALUES
(1, 1, 1, 5, 4, 1, 4.00, 5.00, 80.00, 412, 'Passed', '2026-12-15 10:30:00'),
(2, 2, 2, 4, 4, 0, 4.00, 4.00, 100.00, 365, 'Passed', '2026-12-16 15:10:00'),
(3, 3, 3, 3, 2, 1, 2.00, 3.00, 66.67, 240, 'Passed', '2026-12-16 17:00:00'),
(4, 4, 4, 3, 1, 2, 1.00, 3.00, 33.33, 295, 'Failed', '2026-12-17 09:05:00'),
(5, 2, 1, 5, 5, 0, 5.00, 5.00, 100.00, 320, 'Passed', '2026-12-17 09:40:00');

