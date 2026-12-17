# DegreeMate – Architecture Guide

## 1. Architectural Pattern
DegreeMate follows **Feature-First Clean Architecture** combined with:
- **Repository Pattern** & **Dependency Inversion**
- **Riverpod** (`flutter_riverpod`) for immutable dependency injection and reactive UI state management
- **GoRouter** (`go_router`) for declarative, type-safe navigation
- **SQLite** (`sqflite`) + **SharedPreferences** for offline-first local persistence

## 2. Dependency Rule
```
Presentation (Screens, Widgets, Riverpod Providers)
      ↓
Domain (Entities, Repository Interfaces, Use Cases)
      ↓
Data (Models, Local Data Sources, Repository Implementations)
      ↓
Core Infrastructure (SQLite AppDatabase, SharedPreferences, PDF Storage)
```
UI widgets and screens **never** import `sqflite`, `shared_preferences`, or data sources directly.

## 3. Folder Structure
- `lib/app/`: Application root widget (`app.dart`), GoRouter configuration (`router/`), Light & Dark themes (`theme/`), environment config (`config/`).
- `lib/core/`: Shared constants, custom domain exceptions (`AppException`), SQLite schema & deterministic seed data (`database/`), local storage service, PDF generator/file storage service, localization (`en`, `kn`), and reusable UI widgets.
- `lib/features/`:
  - `auth/`: Splash, Onboarding, Local Login/Register/Forgot Password, Profile & Settings
  - `courses/`: Courses, Semesters, Subjects browsing & Home dashboard summary
  - `materials/`: Study Materials listing, details, reader/PDF viewer, mark-as-read
  - `question_papers/`: Question Papers, Important Q&As, Answer Keys
  - `quiz/`: Quiz Home, Interactive Quiz Runner, Result & Answer Key Review, Quiz History
  - `notes/`: Personal Study Notes (tags, categories, colors, pin favorites, search)
  - `library/`: Bookmarks & Offline Downloads management
  - `progress/`: Study Progress analytics & Notifications

## 4. Future Scalability
If a remote REST API (such as the DegreeMate backend) is connected in V2, new `RemoteDataSource` classes and `RepositoryImpl` implementations can be plugged into the existing Domain `Repository` contracts via Riverpod overrides without rewriting Domain or Presentation layers.

