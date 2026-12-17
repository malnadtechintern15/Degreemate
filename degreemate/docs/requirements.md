# DegreeMate – Requirements Specification (V1)

## 1. Overview
**DegreeMate – Study Materials Hub** is an offline-first Flutter student application designed for undergraduate students (BCA, B.Com, BBA, BA, B.Sc) to organize, study, practice, and track their academic coursework without requiring an active internet connection, remote backend, or admin panel.

## 2. Target Users
- Undergraduate college students across **BCA**, **B.Com**, **BBA**, **BA**, and **B.Sc** programs.

## 3. Core Functional Scope (V1)
1. **Onboarding & Local Student Account**
   - First-launch onboarding slides, local student sign-in/registration/password recovery stored in SQLite + SharedPreferences.
   - Course & semester selection for personalized home dashboard and quick shortcuts.
2. **Courses, Semesters & Subjects Explorer**
   - Browse all degree programs (BCA, B.Com, BBA, BA, B.Sc), Semesters 1–6, and subject syllabi/credits.
3. **Study Materials & Built-in Offline Reader / PDF Export**
   - Search and filter lecture notes, lab manuals, syllabi, e-books, and reference guides.
   - Built-in distraction-free reader (zoom/font-size controls, night reading toggle, mark as read) and local PDF file generation/saving for offline access.
4. **Question Papers, Important Q&A & Answer Keys**
   - Previous year university question papers with year/session filters, model questions, and expandable answer keys.
   - Important exam questions & answers grouped by unit, marks weightage, and difficulty.
5. **Interactive MCQ Quizzes & History**
   - Timed subject-wise MCQ quizzes with instant scoring, pass/fail evaluation, per-question answer key explanations, and persistent attempt history.
6. **Personal Study Notes (Offline CRUD)**
   - Create, edit, delete, search, color-code, tag, categorize, and pin personal revision notes.
7. **Bookmarks, Offline Downloads, Notifications & Progress**
   - Bookmark any material, question paper, Q&A, or quiz.
   - Manage locally saved offline PDF documents in Downloads.
   - View & manage study notifications (mark read/unread).
   - Track study progress (materials read, quizzes passed, average score, notes count).
8. **Themes & Localization**
   - Clean Light Theme (white surface + blue-green teal/cyan palette) and Dark Theme.
   - English (`en`) and Kannada (`kn`) localization support.

## 4. Non-Functional & V1 Constraints
- **100% Offline-First**: Works completely offline using local SQLite (`sqflite`) and `shared_preferences`.
- **No Backend / No Admin Panel**: Zero remote server, zero paid APIs, zero cloud dependencies in V1.
- **Responsive UI**: Supports small phones, standard phones, and tablets cleanly.

