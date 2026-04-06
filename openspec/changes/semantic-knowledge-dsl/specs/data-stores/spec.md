## ADDED Requirements

### Requirement: All Drift tables modeled as Table nodes
The `data_stores.rb` file SHALL declare one Table subclass for every Drift SQLite table in the breakdex-flutter database (schema v14). Each Table SHALL include: columns with types and options, indexes, foreign keys, triggers, concerns, purpose, semantics, and when_missing/when_empty behaviors.

#### Scenario: Complete table coverage
- **WHEN** `Registry.tables` is called after loading data_stores.rb
- **THEN** it returns Table nodes for: MovesTable, CombosTable, ComboMovesTable, FsrsCardsTable, ReviewsTable, AuraLinksTable, AuraPresetsTable, LabsTable, LabMovesTable, LabEntriesTable, MilestonesTable, AchievementsTable, BattleResultsTable, DecksTable, DeckMovesTable, SyncLogTable, AssetManifestTable, AssetCopiesTable, SyncProvidersTable, SyncOperationsTable

### Requirement: Column definitions match Flutter source
Every column declaration SHALL use the exact column name (snake_case of the Dart field name), correct type (:text, :int, :real, :datetime, :boolean), correct nullable/not_null constraint, and correct default value as defined in the Flutter Drift table source files.

#### Scenario: Verification against Flutter source
- **WHEN** the verification spec reads `lib/core/database/tables/moves.dart`
- **THEN** every column in `MovesTable._columns` matches a corresponding Drift column definition in name and type

### Requirement: Concern patterns documented
The `data_stores.rb` file SHALL define concern descriptions at the module level for: SyncAware, Archivable, ContentAddressed, Polymorphic. Each concern SHALL include a semantics description and the shared behavior it represents.

#### Scenario: SyncAware concern described
- **WHEN** the SyncAware concern is defined
- **THEN** it describes: mutations logged to sync_log, two-phase sync (metadata then video), and the SyncDao dependency

### Requirement: Tables carry semantic descriptions
Every Table SHALL include a `semantics` string that explains what the table means in the context of the product — not just its structure but its role in the breakdancer's practice.

#### Scenario: MovesTable semantics
- **WHEN** `MovesTable.semantics` is read
- **THEN** it describes that moves are the atomic unit of the arsenal, everything else depends on moves existing

### Requirement: Tables declare edge-case behaviors
Tables with nullable columns SHALL declare `when_missing` for significant nullable fields, describing what happens in the application when that field is NULL.

#### Scenario: MovesTable video_path missing behavior
- **WHEN** `MovesTable._when_missing[:video_path]` is read
- **THEN** it describes: "move is valid — renders with placeholder, reviews without playback"
