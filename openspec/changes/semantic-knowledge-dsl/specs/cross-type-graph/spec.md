## ADDED Requirements

### Requirement: Graph builds edges across all component types
The Graph SHALL build edges from Table, Token, Screen, and Animation types in addition to existing Feature/Service/Plugin/Theme/System types. All edge types (`depends_on`, `reads_from`, `writes_to`, `renders_with`, `configured_by`, `touches`) SHALL work across type boundaries.

#### Scenario: Table foreign key creates graph edge
- **WHEN** a Table declares `foreign_key :content_hash, references: :asset_manifest_table`
- **THEN** the Graph contains an edge from the declaring Table to `:asset_manifest_table` with type `:foreign_key`

#### Scenario: Feature reads_from Table
- **WHEN** a Feature declares `reads_from :moves_table` and a Table named `MovesTable` exists
- **THEN** `blast_radius(:moves_table)` includes the Feature in its results

#### Scenario: Screen depends_on Feature
- **WHEN** a Screen declares `depends_on :MoveLibrary`
- **THEN** `Graph.upstream(screen_name)` includes the Feature

### Requirement: blast_radius traces full chain across types
`blast_radius` SHALL trace transitively across type boundaries: Table → Feature → Screen, Token → Screen, etc.

#### Scenario: Table change traces to screens
- **WHEN** `blast_radius(:moves_table)` is called
- **AND** MoveLibrary reads_from :moves_table
- **AND** MoveListScreen depends_on :MoveLibrary
- **THEN** results include both MoveLibrary (direct/transitive) and MoveListScreen (transitive)

#### Scenario: Token change traces to all screens
- **WHEN** VisualLanguage Token declares `renders_with :every_screen`
- **AND** `blast_radius(:color_token_names_change)` is called
- **THEN** all Screen components appear in the transitive results

### Requirement: Graph edge types include foreign_key
The Graph SHALL recognize `:foreign_key` as an additional edge type for Table references. This edge type SHALL be included in blast_radius computation but not in upstream traversal (foreign keys are structural, not dependency).

#### Scenario: Foreign key edge exists in graph
- **WHEN** a Table declares a foreign_key
- **THEN** `Graph.edges` includes an Edge with `type: :foreign_key`

### Requirement: Registry provides type-filtered queries
Registry SHALL provide methods: `tables`, `tokens`, `screens`, `animations` — each returning components filtered by kind. Additionally: `tables_with_concern(name)`, `tab_screens`, `modal_screens`.

#### Scenario: Filter by kind
- **WHEN** 20 Table subclasses and 5 Screen subclasses are registered
- **THEN** `Registry.tables.count` returns 20 and `Registry.screens.count` returns 5

#### Scenario: Filter tables by concern
- **WHEN** 6 Tables declare `concern :SyncAware`
- **THEN** `Registry.tables_with_concern(:SyncAware).count` returns 6
