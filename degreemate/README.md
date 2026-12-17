# DegreeMate – Study Materials Hub (Flutter Student App)

An offline-first Flutter application built using **Feature-First Clean Architecture**, **Repository Pattern**, **Riverpod**, **GoRouter**, and **SQLite (`sqflite`)**.

## Features
- **Courses, Semesters & Subjects**: Browse BCA, B.Com, BBA, BA, and B.Sc programs (Semesters 1–6) and subject syllabi offline.
- **Study Materials & Offline Reader**: Search and filter lecture notes, lab manuals, reference guides, e-books, and syllabi; read with zoom/night-mode controls; mark as completed.
- **Question Papers, Important Q&A & Answer Keys**: Access previous year papers, exam-focused Q&As by difficulty/marks, and answer key solutions.
- **Interactive MCQ Quizzes**: Timed quizzes with instant grading, answer key explanations, and persistent attempt history.
- **Personal Study Notes**: Create, edit, delete, search, color-code, tag, categorize, and pin revision notes.
- **Bookmarks & Offline PDF Downloads**: Bookmark resources and export/save real offline `.pdf` files locally via the pure-Dart `pdf` engine.
- **Progress & Notifications**: Track reading completion, quiz pass rates, average scores, and study alerts.
- **Themes & Localization**: Light & Dark Mode + English (`en`) and Kannada (`kn`).

## Architecture
- `lib/app/`: App root, GoRouter navigation, Light/Dark themes, configuration.
- `lib/core/`: SQLite schema & seed data, local storage service, PDF generator service, custom exceptions, localization, shared widgets.
- `lib/features/`: Feature-first Clean Architecture (`domain/`, `data/`, `presentation/`) for `auth`, `courses`, `materials`, `question_papers`, `quiz`, `notes`, `library`, and `progress`.
- `docs/`: Detailed [requirements.md](docs/requirements.md), [architecture.md](docs/architecture.md), and [decisions.md](docs/decisions.md).

## Running Locally
```bash
cd degreemate
flutter pub get
flutter analyze
flutter test
flutter run
```

## Demo Student Account (Local Offline Seed)
- **Email**: `student@degreemate.edu`
- **Password**: `Student@123`
