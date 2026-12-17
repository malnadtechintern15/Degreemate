# DegreeMate – Study Materials Hub (Admin Panel)

A complete, responsive, and secure web-based Admin Panel for **DegreeMate – Study Materials Hub**, built with **PHP 8+, MySQL (PDO), HTML5, CSS3, JavaScript, and Bootstrap 5**.

## Features Implemented
- **Secure Authentication**: Admin Login & Logout (`login.php`, `logout.php`) using PHP sessions, `session_regenerate_id()`, `password_hash()` / `password_verify()`, and CSRF token protection on all state-changing actions.
- **Dynamic Dashboard** (`index.php`): Live statistics cards, Chart.js course resource breakdown & quiz outcome charts, quick actions, and recent activity tables.
- **Course Management** (`courses.php`): Pre-seeded with BCA, B.Com, BBA, BA, and B.Sc. Full Add, View, Edit, Delete, Search, and Filter.
- **Semester Management** (`semesters.php`): Course-linked semesters with full CRUD, search, and filtering.
- **Subject Management** (`subjects.php`): Course & Semester dependent dropdowns with full CRUD, search, and filtering.
- **Study Materials PDF Upload** (`materials.php`): Secure PDF validation (extension, `finfo` MIME check, `%PDF-` header check, max 25 MB), organized into `uploads/materials/<course>/`, with inline PDF viewer & downloader (`view_pdf.php`).
- **Previous Year Question Papers** (`question_papers.php`): Secure PDF uploads into `uploads/question_papers/<course>/`, tagged by exam year, session, and university.
- **Important Questions & Answers** (`important_qa.php`): Unit-wise exam questions, model answers, marks weightage, difficulty, and frequently asked flags.
- **Quiz Management & MCQs + Answer Keys** (`quizzes.php`, `quiz_questions.php`): Create quizzes, manage 4-option MCQs, answer keys (`A/B/C/D`), explanations, and auto-sync total marks.
- **Student Account Management** (`students.php`): Full CRUD, bcrypt password hashing, status management, and student activity metrics.
- **Notifications Management** (`notifications.php`): Targeted announcements (Global or Course/Semester-specific).
- **Bookmarks Management** (`bookmarks.php`): View, add, edit, delete, search, and filter student bookmarks across materials, papers, Q&As, and quizzes.
- **Quiz Results** (`quiz_results.php`): Scorecards, pass/fail calculations, average scores, pass rate metrics, search, and filters.
- **Admin Profile** (`profile.php`): Update admin details and securely change password.

## XAMPP Setup Instructions
1. Place the project folder inside `C:\xampp\htdocs\Degreemate`.
2. Start **Apache** and **MySQL** from the XAMPP Control Panel.
3. Import `database/degreemate.sql` via phpMyAdmin (`http://localhost/phpmyadmin`) or MySQL CLI:
   ```sql
   SOURCE c:/xampp/htdocs/Degreemate/database/degreemate.sql;
   ```
4. Open `http://localhost/Degreemate/` in your browser.
5. Sign in with the default administrator credentials:
   - **Username:** `admin` (or `admin@degreemate.edu`)
   - **Password:** `Admin@123`

