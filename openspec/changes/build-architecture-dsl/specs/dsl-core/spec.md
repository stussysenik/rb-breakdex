## ADDED Requirements

### Requirement: Base classes for architecture components
The DSL SHALL provide base classes `Breakdex::System`, `Breakdex::Feature`, `Breakdex::Service`, `Breakdex::Plugin`, and `Breakdex::Theme` that architecture components inherit from. Each base class SHALL automatically register instances in a global `Breakdex::Registry` when defined.

#### Scenario: Define a feature with base class
- **WHEN** a Ruby class inherits from `Breakdex::Feature` and declares `purpose "some text"`
- **THEN** the class is registered in `Breakdex::Registry.features` with its name and purpose

#### Scenario: Define a service with base class
- **WHEN** a Ruby class inherits from `Breakdex::Service`
- **THEN** the class is registered in `Breakdex::Registry.services`

### Requirement: Declarative relationship methods
The DSL SHALL provide these declarative methods on all base classes: `depends_on`, `writes_to`, `reads_from`, `renders_with`, `edited_by`, `configured_by`, `touches`, `breaks_if`, `validated_by`, `routes`, `status`, `purpose`, `platform`, `language`, `file`. Each method SHALL accept one or more symbols or strings and store them as relationships on the component.

#### Scenario: Declare dependencies
- **WHEN** a class calls `depends_on :moves_dao, :video_service`
- **THEN** `component.depends_on` returns `[:moves_dao, :video_service]`

#### Scenario: Declare failure conditions
- **WHEN** a class calls `breaks_if :schema_changes, :routing_changes`
- **THEN** `component.breaks_if` returns `[:schema_changes, :routing_changes]`

#### Scenario: Declare routes
- **WHEN** a class calls `routes "/moves", "/moves/move/:id"`
- **THEN** `component.routes` returns `["/moves", "/moves/move/:id"]`

### Requirement: Registry collects all components
The DSL SHALL maintain a `Breakdex::Registry` singleton that collects all declared components. The registry SHALL support lookup by name, by kind (feature/service/plugin/theme), and by relationship (all components that `depends_on :X`).

#### Scenario: Lookup by name
- **WHEN** a feature named `MoveLibrary` is declared
- **THEN** `Breakdex::Registry.find("MoveLibrary")` returns the component

#### Scenario: Lookup by kind
- **WHEN** three features and two services are declared
- **THEN** `Breakdex::Registry.features.count` returns 3 and `Breakdex::Registry.services.count` returns 2

#### Scenario: Lookup by relationship
- **WHEN** `MoveLibrary` declares `depends_on :moves_dao` and `FlashcardReview` also declares `depends_on :moves_dao`
- **THEN** `Breakdex::Registry.depending_on(:moves_dao)` returns both components

### Requirement: Module namespacing for clusters
The DSL SHALL support Ruby modules as cluster namespaces. Classes declared inside a module (e.g., `module Arsenal; class MoveLibrary < Feature; end; end`) SHALL be registered with their full namespace path.

#### Scenario: Namespaced component registration
- **WHEN** `Arsenal::MoveLibrary` is declared inside `module Arsenal`
- **THEN** `Breakdex::Registry.find("Arsenal::MoveLibrary")` returns the component
- **AND** `Breakdex::Registry.clusters` includes `"Arsenal"`
