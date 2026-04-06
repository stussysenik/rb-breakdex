## ADDED Requirements

### Requirement: All eight clusters modeled
The architecture file SHALL declare all eight Breakdex clusters as Ruby modules: `Arsenal`, `ReviewEngine`, `FlowGraph`, `Analytics`, `SyncInfrastructure`, `DesignSystem`, `NativeBridge`, and `Experimental`. Each module SHALL contain at least one class inheriting from the appropriate base class.

#### Scenario: All clusters present
- **WHEN** `require 'breakdex/architecture'` is loaded
- **THEN** `Breakdex::Registry.clusters` includes all eight cluster names

### Requirement: Entity declarations match database tables
Every Drift table in the Flutter repo's `lib/core/database/tables/` directory SHALL have a corresponding declaration in the architecture model. Each entity declaration SHALL specify `reads_from` and `writes_to` relationships that trace to actual DAO operations.

#### Scenario: Moves entity maps to moves table
- **WHEN** the architecture declares a `Move` entity
- **THEN** it specifies fields that match the columns in `tables/moves.dart` (id, name, learningState, category, videoPath, contentHash, createdAt, archivedAt)

#### Scenario: FsrsCard entity maps to fsrs_cards table
- **WHEN** the architecture declares an `FsrsCard` entity
- **THEN** it specifies the polymorphic key (`entityId`, `entityType`) and scheduling fields (stability, difficulty, due, reps, lapses, fsrsState)

### Requirement: Screen declarations match routes
Every GoRouter route in the Flutter repo's `app_router.dart` SHALL have a corresponding screen declaration with a `routes` method call. The route strings in the DSL SHALL match the actual route patterns.

#### Scenario: Arsenal route mapped
- **WHEN** the architecture declares `MoveListScreen`
- **THEN** `routes` includes `"/moves"`

#### Scenario: Drill route mapped
- **WHEN** the architecture declares `FlashcardReviewScreen`
- **THEN** `routes` includes `"/drill"`

### Requirement: Native plugin declarations match Swift files
Each native Swift plugin file in `ios/Runner/` SHALL have a corresponding `Plugin` class declaration with a `file` method pointing to the actual Swift file path.

#### Scenario: Video album plugin mapped
- **WHEN** the architecture declares `VideoAlbum`
- **THEN** `file` returns `"ios/Runner/VideoAlbumPlugin.swift"`

### Requirement: Swift ancestor modeled as legacy module
The Swift prototype repo SHALL be modeled as a `BreakdexSwift` class with `status :superseded_by_flutter`. It SHALL declare its 4 entities (Move, Review, Combo, ComboMove) and its design system (IBM Plex Mono).

#### Scenario: Legacy module exists
- **WHEN** the architecture is loaded
- **THEN** `Breakdex::Registry.find("BreakdexSwift")` exists with `status` including `:stage_1_complete`

### Requirement: Architecture file reads as documentation
The `lib/breakdex/architecture.rb` file SHALL use comments to separate clusters and include a header comment explaining the system thesis. A developer reading only this file SHALL understand the system's purpose, clusters, key dependencies, and failure modes.

#### Scenario: File has readable structure
- **WHEN** a developer opens `lib/breakdex/architecture.rb`
- **THEN** the file starts with a comment block describing the Breakdex system thesis
- **AND** each cluster is separated by a comment header (e.g., `# ── SPINE: Arsenal ──`)
