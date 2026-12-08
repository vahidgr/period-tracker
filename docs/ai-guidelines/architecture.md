# Architecture

## Mandatory client platform support and UI specification

Every client-facing app developed in this workspace must support iOS, iPadOS, and macOS. Its project configuration must explicitly support all three destinations; iOS and iPadOS may share an Xcode target. Its UI must be designed for each platform. A screen or flow omitted from a platform must be identified in the specification and approved by the engineer as a product decision; agents must not infer platform exclusions.

Maintain a version-controlled specification at `docs/apps/<AppName>/ui-spec.md` in the app's repository. Before implementing a new app or client-facing feature, complete the relevant specification. For existing apps, update the affected section before changing its UI. Do not begin UI implementation while required platform decisions remain undefined; ask the engineer to resolve them.

For every screen and user flow, the specification must define:

- Availability on iOS, iPadOS, and macOS, including any engineer-approved platform differences.
- Navigation and information hierarchy on each platform.
- Layout behavior for iPhone, iPad, and Mac window sizes, including rotation, multitasking, and resizing where supported.
- Supported input and interaction behavior, including touch, keyboard, pointer, and trackpad where applicable.
- Visual structure and the `DesignSystem` components used.
- Loading, empty, success, error, validation, and disabled states where applicable.
- Accessibility behavior, localization, and content expansion.
- Acceptance criteria and the tests that verify the platform-specific behavior.

Use adaptive layouts and platform conventions; do not treat a scaled phone layout as iPad or Mac support. The specification must identify what is shared across platforms and what differs so implementation and review can check each decision.

## Mandatory feature package structure

Every feature is a Swift package and must use the following layer and role structure. Each concrete production type belongs under the appropriate role directory, in a directory named exactly for that type, with one top-level production type in a same-named Swift file.

```text
<Feature>/
└── Sources/
    └── <Feature>/
        ├── composition/
        │   └── <CompositionType>/<CompositionType>.swift
        ├── data/
        │   ├── repository/
        │   │   └── <RepositoryType>/<RepositoryType>.swift
        │   ├── Mapper/
        │   │   └── <DataMapperType>/<DataMapperType>.swift
        │   └── dataModel/
        │       └── <DataModelType>/<DataModelType>.swift
        ├── domain/
        │   ├── DomainModel/
        │   │   └── <DomainModelType>/<DomainModelType>.swift
        │   ├── DomainAction/
        │   │   └── <DomainActionType>/<DomainActionType>.swift
        │   ├── UseCase/
        │   │   └── <UseCaseType>/<UseCaseType>.swift
        │   ├── Service/
        │   │   └── <ServiceType>/<ServiceType>.swift
        │   ├── Mapper/
        │   │   └── <DomainMapperType>/<DomainMapperType>.swift
        │   └── State/
        │       └── <DomainStateType>/<DomainStateType>.swift
        └── presentation/
            ├── Token/
            │   └── <TokenType>/<TokenType>.swift
            ├── Component/
            │   └── <ComponentType>/<ComponentType>.swift
            ├── View/
            │   └── <ViewType>/<ViewType>.swift
            ├── Controller/
            │   └── <ControllerType>/<ControllerType>.swift
            ├── ViewModel/
            │   └── <ViewModelType>/<ViewModelType>.swift
            ├── UIModel/
            │   └── <UIModelType>/<UIModelType>.swift
            ├── UserAction/
            │   └── <UserActionType>/<UserActionType>.swift
            ├── Mapper/
            │   └── <PresentationMapperType>/<PresentationMapperType>.swift
            └── State/
                └── <ViewStateType>/<ViewStateType>.swift
```

The required path pattern is `Sources/<Feature>/<Layer>/<Type>/<Type>.swift`; for example, `Sources/Catalog/domain/UseCase/SelectProduct/SelectProduct.swift`. Here `<Layer>` is the full layer and role path shown above, such as `domain/UseCase`, and `<Type>` is the concrete Swift type name. Mirror this organization for tests under `Tests/<Feature>Tests/`, using a same-named test directory and a `<Type>Tests.swift` file.

Use `data/Mapper` for `DataMapper`, `domain/Mapper` for `DomainMapper`, and `presentation/Mapper` for presentation mappers such as `UIMapper` and `StateMapper`. Use `domain/State` for `DomainState` and its domain state container, `domain/DomainAction` for `DomainAction`, `presentation/State` for `ViewState`, `presentation/UIModel` for `UIModel`, and `presentation/UserAction` for `UserAction`. A presentation controller handles platform lifecycle and binds the view to its view model; it contains no business logic. Keep test doubles and test-only helpers in test targets rather than production role directories.

Use `presentation/Token` and `presentation/Component` for shared visual values and reusable UI definitions in MuffinDesignSystem. Other feature packages consume these shared types rather than defining their own design tokens or reusable view components.

### Composition

- A `Composition` type assembles an application's or feature's dependency graph, such as repositories, services, UseCase containers, state containers, and ViewModels.
- It performs construction and dependency injection only; it contains no product behavior, state transitions, or platform view lifecycle handling.
- It may depend on types from the layers it composes. Other layers must not depend on a Composition type.
- Keep feature composition roots under `Sources/<Feature>/composition/<CompositionType>/<CompositionType>.swift`. The app lifecycle may call a feature's Composition root to construct its presentation entry point.
- Mirror Composition tests under `Tests/<Feature>Tests/composition/<CompositionType>/<CompositionType>Tests.swift` when composition behavior needs verification; do not write initializer-only tests.

Do not put multiple top-level production types in one file, put a type in a different layer for convenience, or omit its type-named directory. If a type does not fit this structure, stop and ask the engineer how to classify it before adding it.

## Conflicts with an existing project

Before implementation, compare the target project with this architecture. If its established structure or responsibilities conflict with these rules, stop and ask the engineer to choose whether to follow the existing architecture for the request or initiate a rewrite to align the project with this guide. Do not silently adapt, mix architectures, or begin affected implementation before the engineer decides. Record a decision intended to persist in project-specific guidance.

## Application and features

- The main app is a lifecycle manager. It depends on features as Swift packages.
- Each feature is a Swift package.

## Client-facing app layers

### View

- Uses the project's UI framework (see [tech stack](tech-stack.md)) and contains no logic.
- Depends on `ViewModel` and uses `UIModel` to populate views.
- Custom view definitions are not allowed across features. Feature-owned views live in the feature module; shared components come from `DesignSystem` once it exists.
- Hardcoded strings are not allowed. All text comes from `Localization`.

### UIModel

- A `struct` when the view is stateless; a `final class` when the view is stateful.
- Contains only the information needed to populate the view and `UserAction`.

### ViewModel

- Uses `@MainActor` and `@Observable` and contains zero logic.
- Holds `ViewState`, `StateMapper`, and `StateContainer`.
- Has `send(_ action: UserAction)`.
- `send(_:)` switches over `UserAction` and specifies which `DomainAction` or actions to send to `StateContainer` for each case. This is coordination, not business logic.
- Observes changes to `DomainState` in `StateContainer`. For every update, invokes `StateMapper`, then assigns the generated `ViewState` to `viewState`. This is coordination, not business logic.
- Only `send(_:)` and `viewState` are internal.
- Uses `Mutex` to call `StateContainer`'s async API.

### UserAction

- An enum representing taps, gestures, scrolls, and holds possible by the user.
- Cases are defined based on the view and feature requirements.

### ViewState

- An `@MainActor final class` mutable object observable by the view through `ViewModel`.
- Its fields are `UIModel`s.

### StateMapper

- Maps `DomainState` to `ViewState`.
- Depends on all `UIMapper`s.

### UIMapper

- A `struct` with no dependencies, or dependencies on other `UIMapper`s when necessary.
- Maps `DomainModel` to `UIModel`.

### StateContainer

- A custom global actor, `@Observable` and `final class`.
- Holds `DomainState` and `UseCaseContainer`.
- Exposes `func send(_ action: DomainAction) async`, which uses `UseCaseContainer` to call the UseCases needed to perform actions.
- Every action results in a `DomainState` mutation.
- When `DomainState` changes, it is mapped to `ViewState` through the Observation API.

### UseCase

- A `struct` with one internal concurrent method.
- May depend on `Repository` and `Service`; UseCases cannot depend on other UseCases. Repositories return `DomainState` directly to UseCases, while Services remain independent of `DomainState`.
- Extract logic that must be shared into a `Service`.
- The method takes the existing `DomainState` and the associated value for its designated `DomainAction` case, mutates the value, and returns only a new `DomainState`.
- Example: `@concurrent func selectProduct(_ existingState: DomainState, _ action: ProductSelectionAction) async -> DomainState`.

### DomainModel

- An immutable `struct` containing all information needed to perform logic and compose a `UIModel` in the presentation layer.

### DomainAction

- A single enum whose cases represent every single, small logical action and contain their designated payloads. `StateContainer` intercepts its cases and forwards them to the corresponding UseCases.
- Examples: `logImpression(ImpressionPayload)`, `paginate(current: Int, next: Int)`.

### Service

- A `struct` containing small pieces of logic, shared or otherwise.
- Does not depend on `DomainState`.
- Method parameters contain only the minimum information needed to operate.

### Repository

- A `struct` depending only on infrastructure services for networking and persistence.
- Has one method, which returns `DomainState`.

### DataModel

- An immutable `Codable` `struct` representing data from the network and/or persistence.

### DataMapper

- Converts external transport or persistence records into feature-owned `DataModel` values at the data boundary.
- May depend on the external record types and feature `DataModel` types it converts. It performs no networking, persistence I/O, domain decisions, or presentation mapping.
- Keep the mapper under `Sources/<Feature>/data/Mapper/<DataMapperType>/<DataMapperType>.swift` and mirror behavior tests under `Tests/<Feature>Tests/data/Mapper/<DataMapperType>/<DataMapperType>Tests.swift`.

### DomainMapper

- Maps `DataModel` to `DomainModel`.
- Removes incomplete information and composes data into a meaningful, logical `DomainModel` structure.

## Infrastructure

### NetworkService

- Uses `URLSession` to fetch remote data.

### PersistenceService

- Uses Core Data to save and retrieve information on disk.

### ValidationService

- Validates external or imported data at an infrastructure boundary using the authoritative schema implementation.
- Keep third-party schema types and validators private to Infrastructure; expose a narrow, typed validation contract to consuming features.
- Do not perform project-library persistence, naming, presentation-state updates, or user-facing error mapping in a ValidationService.
- Mirror behavior tests under the Infrastructure test target for accepted and rejected input, including logged failure paths.

### AnalyticsService

- Uses a technology chosen by the engineer to gather user behavior.

### ObservabilityService

- Logs misbehavior and unexpected code paths locally for developers, only in `DEBUG` configuration.
- Also handles remote logs if the engineer chooses a technology for them.

## Feature modules and DesignSystem (engineer-approved amendment)

- Each feature gets its own module (a Swift package). All UI related to a feature stays inside that feature's module.
- A component or token moves to the DesignSystem module only when two or more features use it. Until then it stays in the feature that uses it.
- If no component or token is reused across features, the project has no DesignSystem module. Do not create an empty or placeholder one.
- A single-feature app therefore has one feature module and no DesignSystem module. The rules below apply only once a DesignSystem module exists.

## DesignSystem

Applies only when a shared DesignSystem module exists (see the amendment above).

- Contains standardized fonts, sizes, and spacing in a compiler-safe form.
- Holds every shared component, such as buttons with maximum customization options.
- Defines styles for every component.
- Feature layers cannot assemble or patch views together at will; this module defines the components allowed for use.
- All component definitions belong in this module.
- Organize design tokens under `Sources/MuffinDesignSystem/presentation/Token/<TokenType>/<TokenType>.swift`. Tokens include semantic colors, fonts, spacing, corner radii, and other shared visual values. Keep them immutable and free of feature behavior.
- Organize reusable shared UI components and component styles under `Sources/MuffinDesignSystem/presentation/Component/<ComponentType>/<ComponentType>.swift`. Put screen-level compositions under `presentation/View`; do not define feature-owned component implementations in feature packages.
- Mirror both roles under `Tests/MuffinDesignSystemTests/presentation/Token/` and `Tests/MuffinDesignSystemTests/presentation/Component/`, with same-named test directories. Test token values where they express a contract and test component behavior where it is observable.

## Localization

- Contains all strings supplied to views.
- Supports `ar-SA`, `de-DE`, `en-GB`, `en-US`, `es-ES`, `fr-FR`, `it`, `ko`, `nl-NL`, `no`, `pt-BR`, `pt-PT`, `sv`, and `zh-Hans`.
- Every text added to a view must be declared in this module and translated into all supported languages.
