# Architectural Decision Records (ADRs)

## ADR-001: Offline-First SQLite (`sqflite`) + `shared_preferences`
- **Context**: V1 must run completely offline without a server database or backend.
- **Decision**: Use `sqflite` for relational academic content (courses, semesters, subjects, materials, question papers, Q&As, quizzes, quiz questions, quiz results, bookmarks, downloads, personal notes, notifications, local users) and `shared_preferences` for lightweight preferences (theme mode, locale, onboarding completion, active local user ID).
- **Consequences**: Relational queries, search, filtering, and persistence across app restarts work reliably offline and are testable via `sqflite_common_ffi` in unit tests.

## ADR-002: Riverpod (`flutter_riverpod`) for DI and State
- **Context**: Strict separation between UI and business/data layers is required.
- **Decision**: Expose `AppDatabase` and `LocalStorageService` as top-level Riverpod providers, bind Repository interfaces to SQLite implementations in feature provider files, and consume Use Cases from `FutureProvider` / `StateNotifierProvider` controllers.

## ADR-003: Pure-Dart PDF Generation for Offline Downloads
- **Context**: Without a backend server, students still need to save and view real offline PDF files in Downloads.
- **Decision**: Use the pure-Dart `pdf` package to generate real `.pdf` files on-device inside the app's documents directory when saving materials or question papers offline, while displaying an interactive built-in reader with zoom, night mode, and page navigation.

## ADR-004: Feature-First Clean Architecture Without Over-Engineering
- **Context**: DegreeMate covers multiple student workflows, so boilerplate must remain maintainable and under 500 lines per file.
- **Decision**: Organize strictly by feature with clean `domain/`, `data/`, and `presentation/` boundaries, avoiding redundant pass-through classes while keeping repository contracts and meaningful use cases testable.

