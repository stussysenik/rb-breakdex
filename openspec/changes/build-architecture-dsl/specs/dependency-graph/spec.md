## ADDED Requirements

### Requirement: Graph built from DSL declarations
The system SHALL build a directed graph from all `depends_on`, `writes_to`, `reads_from`, `renders_with`, `configured_by`, `touches`, and `breaks_if` declarations. Each declaration creates an edge from the declaring component to the referenced target.

#### Scenario: depends_on creates edge
- **WHEN** `MoveLibrary` declares `depends_on :moves_dao`
- **THEN** the graph contains an edge from `MoveLibrary` to `moves_dao` with type `:depends_on`

#### Scenario: Multiple relationship types create typed edges
- **WHEN** `FlashcardReview` declares `reads_from :moves_table` and `writes_to :reviews_table`
- **THEN** the graph contains edges of type `:reads_from` and `:writes_to` respectively

### Requirement: Upstream traversal
The system SHALL provide `upstream(component_name)` that returns all components the named component depends on, transitively. Traversal SHALL follow `depends_on`, `reads_from`, and `configured_by` edges.

#### Scenario: Direct upstream
- **WHEN** `MoveLibrary` depends on `moves_dao` and `video_service`
- **THEN** `graph.upstream("MoveLibrary")` includes both

#### Scenario: Transitive upstream
- **WHEN** `FlashcardReview` depends on `FsrsScheduler` which depends on `fsrs_library`
- **THEN** `graph.upstream("FlashcardReview")` includes `FsrsScheduler` and `fsrs_library`

### Requirement: Downstream traversal
The system SHALL provide `downstream(component_name)` that returns all components that depend on the named component, transitively. This answers "what is affected if I change X?"

#### Scenario: Direct downstream
- **WHEN** `moves_dao` is depended on by `MoveLibrary` and `FlashcardReview`
- **THEN** `graph.downstream("moves_dao")` includes both

### Requirement: Blast radius computation
The system SHALL provide `blast_radius(target)` that combines downstream traversal with `breaks_if` declarations to produce a ranked list of affected components. Components with explicit `breaks_if` mentioning the target SHALL be ranked higher than transitively-discovered components.

#### Scenario: Table change blast radius
- **WHEN** querying `blast_radius("moves_table")`
- **THEN** the result includes all components that `reads_from` or `writes_to` `moves_table`, plus all components that declare `breaks_if :moves_table_schema_changes` ranked first

#### Scenario: Route change blast radius
- **WHEN** querying `blast_radius("app_router")`
- **THEN** the result includes all components with `routes` declarations

### Requirement: Cycle detection
The graph builder SHALL detect and report circular dependencies. If component A depends on B and B depends on A, the system SHALL raise a warning (not an error) listing the cycle.

#### Scenario: No false cycles
- **WHEN** the Breakdex architecture is loaded (which has no circular dependencies)
- **THEN** `graph.cycles` returns an empty array
