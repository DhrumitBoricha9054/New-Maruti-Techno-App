# Project Architecture & Agent Instructions (Flutter: BLoC + Clean Architecture)

> **Mandatory for all AI agents:** Read and follow every rule in this file before creating, modifying, or refactoring any code in this repository.

---

## 1. Core Architectural Principles

This project follows **Feature-First Clean Architecture** combined with **BLoC (`flutter_bloc`)** for presentation state management.

### The Dependency Rule (Strict)
Dependencies must point **inward only**:

`Presentation  --->  Domain  <---  Data`

- **Domain Layer (`domain/`)**: Pure Dart only. **Must NEVER import** `flutter/*`, `flutter_bloc`, `bloc`, `dio`, `http`, `shared_preferences`, `sqflite`, `hive`, or any UI/data/framework package. Contains business entities, abstract repository contracts, and use cases.
- **Data Layer (`data/`)**: Depends on `domain/` and `core/`. Implements domain repository contracts, talks to remote/local data sources, handles JSON/DB serialization via Models, and maps exceptions into domain `Failure`s. **Must NEVER import** anything from `presentation/`.
- **Presentation Layer (`presentation/`)**: Depends on `domain/` and `core/`. Contains BLoCs/Cubits, pages, and widgets. **Must NEVER import** anything from `data/` (no direct `DataSource`, `RepositoryImpl`, or `Model` imports).

---

## 2. Folder Structure

Organize code by **feature** under `lib/features/`, with shared infrastructure in `lib/core/`:

```text
lib/
├── core/
│   ├── di/                  # Dependency injection setup (e.g., injection_container.dart)
│   ├── error/               # Failures (domain-safe) & Exceptions (data-only)
│   ├── network/             # HTTP client, interceptors, connectivity checks
│   ├── router/              # App routing & navigation configuration
│   ├── theme/               # AppTheme, colors, typography, spacing
│   ├── usecase/             # Base UseCase & NoParams contracts
│   ├── utils/               # Pure helpers, formatters, validators, constants
│   └── widgets/             # Reusable presentation widgets shared across features
│
├── features/
│   └── <feature_name>/
│       ├── data/
│       │   ├── datasources/ # Abstract DataSource + Remote/Local implementations
│       │   ├── models/      # DTOs (fromJson/toJson) + mapping to/from Entities
│       │   └── repositories/# <Feature>RepositoryImpl implementing domain contract
│       ├── domain/
│       │   ├── entities/    # Immutable pure-Dart business objects
│       │   ├── repositories/# Abstract <Feature>Repository interfaces
│       │   └── usecases/    # Single-purpose business actions (one class per action)
│       └── presentation/
│           ├── bloc/        # <Feature>Bloc, <Feature>Event, <Feature>State (or cubit/)
│           ├── pages/       # Full screen routes / Scaffolds
│           └── widgets/     # Feature-specific UI components
│
└── main.dart                # App bootstrap, DI init, root App widget

test/
├── core/
└── features/
    └── <feature_name>/
        ├── data/            # Model, DataSource, and RepositoryImpl unit tests
        ├── domain/          # UseCase unit tests
        └── presentation/    # BLoC tests & widget tests
```

---

## 3. Layer Rules & Conventions

### A. Domain Layer (`domain/`)
1. **Entities (`entities/`)**:
   - Plain immutable Dart classes (`final` fields, `const` constructor, value equality via `Equatable` or manual `==`/`hashCode`).
   - Contain **zero** serialization logic (`fromJson` / `toJson` belong in `data/models/`).
   - Provide `copyWith` only when domain transformations require it.
2. **Repositories (`repositories/`)**:
   - Abstract interfaces (`abstract interface class` or `abstract class`).
   - Return domain types wrapped in a typed result/either (e.g., `Future<Either<Failure, Entity>>` or `Future<Result<Entity>>`) — **never** throw raw exceptions across the domain boundary and **never** return Data Models.
3. **Use Cases (`usecases/`)**:
   - One class per business action (e.g., `GetInventoryItems`, `UpdateStockQuantity`).
   - Depend on the abstract repository interface (injected via constructor).
   - Expose a single `call(Params params)` method (use `NoParams` when no input is needed).
   - Keep business rules, orchestration, and domain validation inside UseCases, not in BLoCs or Widgets.

### B. Data Layer (`data/`)
1. **Models (`models/`)**:
   - Responsible for JSON / DB serialization (`fromJson`, `toJson`, `fromDb`, etc.).
   - Convert cleanly to/from domain Entities (`toEntity()`, `fromEntity(Entity)`), or extend the Entity only when fields match 1:1 without polluting Entity purity. Prefer explicit `toEntity()` mapping for non-trivial schemas.
2. **Data Sources (`datasources/`)**:
   - Define an abstract `<Feature>RemoteDataSource` / `<Feature>LocalDataSource` and concrete implementation(s).
   - Throw typed `Exception`s (`ServerException`, `CacheException`, `UnauthorizedException`) on failure. Do not return `Failure` objects from data sources.
3. **Repository Implementations (`repositories/`)**:
   - Implement `<Feature>Repository`.
   - Catch `Exception`s from data sources and convert them to domain `Failure`s (`ServerFailure`, `CacheFailure`, `NetworkFailure`, `ValidationFailure`).
   - Coordinate remote-first / cache-fallback logic here.

### C. Presentation Layer (`presentation/`)
1. **BLoC vs Cubit**:
   - Default to **`Bloc`** (Events + States) for feature flows, async requests, multi-step workflows, or anything needing event traceability / concurrency transformers (`droppable`, `restartable`, `debounce`).
   - Use **`Cubit`** only for simple, localized UI state (e.g., tab index, filter toggle, step indicator).
2. **BLoC Rules**:
   - Inject **UseCases** into BLoCs/Cubits — never inject Repositories, DataSources, or HTTP clients directly.
   - Never hold `BuildContext`, `TextEditingController`, `ScrollController`, or `Widget` instances inside a BLoC or State.
   - **Events**: Immutable classes named as past-tense actions or explicit requests (e.g., `ItemsLoaded`, `ItemSubmitted`, `SearchQueryChanged`).
   - **States**: Immutable classes (with `Equatable` or `sealed` subclasses). Use either:
     - a single state class with a `status` enum (`initial`, `loading`, `success`, `failure`) + nullable `data` & `errorMessage` (preferred when preserving previous data during reloads/pagination), or
     - a `sealed class <Feature>State` hierarchy (`Initial`, `Loading`, `Loaded`, `Error`) when states have strictly distinct payloads.
   - Map `Failure`s to user-safe messages/codes inside the BLoC or a presentation error mapper.
3. **Pages & Widgets (`pages/`, `widgets/`)**:
   - Keep `build()` methods clean and declarative; extract sub-widgets into private/feature widgets instead of deep nesting.
   - Provide feature BLoCs at the route/page boundary using `BlocProvider(create: (_) => sl<MyBloc>())`. Do **not** register screen-scoped BLoCs as global singletons.
   - Only use `BlocProvider.value` when passing an existing BLoC into a sub-route or dialog.
   - Use `BlocBuilder` for rendering, `BlocListener` for one-off side effects (navigation, snackbars, dialogs), `BlocConsumer` when both are needed, and `BlocSelector` to avoid unnecessary rebuilds.
   - Never place API calls, raw JSON parsing, or business logic inside `StatefulWidget.initState()` or callbacks—dispatch a BLoC event instead.

---

## 4. Dependency Injection (`core/di/`)

- Register dependencies bottom-up:
  1. External clients / core services (`Dio`, `SharedPreferences`, network info) -> `registerLazySingleton`
  2. DataSources -> `registerLazySingleton<XDataSource>(() => XDataSourceImpl(...))`
  3. Repositories -> `registerLazySingleton<XRepository>(() => XRepositoryImpl(...))`
  4. UseCases -> `registerLazySingleton(() => MyUseCase(sl()))`
  5. BLoCs / Cubits -> **`registerFactory`** (so closing a screen properly disposes its BLoC without stale state). Only app-wide BLoCs (e.g., `AuthBloc`, `ThemeCubit`) may be singletons.

---

## 5. Package Awareness

Before writing code that imports third-party packages (such as `flutter_bloc`, `equatable`, `get_it`, `fpdart`, `dartz`, `go_router`, `dio`, `bloc_test`, `mocktail`), **always inspect `pubspec.yaml` first**:
- Use only packages already declared in `pubspec.yaml`, OR install missing required packages cleanly (`flutter pub add ...`) when implementing the first feature/core setup.
- Do not invent or import undeclared packages.

---

## 6. Testing Requirements

For every new feature or non-trivial change, add/update tests in `test/features/<feature_name>/`:
- **Domain**: Test every UseCase (success and failure paths) with mocked Repositories.
- **Data**: Test Model `fromJson`/`toJson`/`toEntity` and `RepositoryImpl` exception-to-`Failure` mapping with mocked DataSources.
- **Presentation**: Test BLoCs (`blocTest` or stream expectations) verifying emitted states for all events and failure paths.

---

## 7. Agent Workflow Checklist

1. **Inspect first**: Check `pubspec.yaml`, `lib/core/`, and existing `lib/features/` to match installed packages and existing conventions.
2. **Build inside-out**:
   - Step 1: `domain/` (`Entity`, abstract `Repository`, `UseCase`)
   - Step 2: `data/` (`Model`, `DataSource`, `RepositoryImpl`)
   - Step 3: `presentation/` (`Event`/`State`/`Bloc`, `Page`, `Widgets`)
   - Step 4: Wire dependencies in `core/di/` and route in `core/router/`
   - Step 5: Write unit & BLoC tests under `test/`
3. **Verify**: Run `flutter analyze` and `flutter test` after changes and ensure zero errors or failing tests.
