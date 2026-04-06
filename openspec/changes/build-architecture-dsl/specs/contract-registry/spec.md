## ADDED Requirements

### Requirement: Contract data structure
Each component in the registry SHALL expose a contract hash with keys: `name`, `kind`, `cluster`, `owns`, `reads`, `writes`, `controlled_by`, `failure_modes`, and `safe_change_notes`. Missing fields SHALL default to empty arrays or nil.

#### Scenario: Full contract for a feature
- **WHEN** `MoveLibrary` declares `reads_from :moves_table`, `writes_to :moves_table`, `breaks_if :schema_changes`, and has a `safe_change` annotation
- **THEN** `MoveLibrary.contract` returns a hash with all fields populated

#### Scenario: Minimal contract for a plugin
- **WHEN** `VisionML` only declares `purpose`, `platform`, `file`, and `status`
- **THEN** `VisionML.contract` returns a hash with `owns`, `reads`, `writes` as empty arrays

### Requirement: Contract search by relationship
The registry SHALL support `contracts_reading(target)` and `contracts_writing(target)` to find all components that read from or write to a given target.

#### Scenario: Find all writers to reviews table
- **WHEN** calling `Breakdex::Registry.contracts_writing(:reviews_table)`
- **THEN** result includes `FlashcardReview` and `FsrsScheduler` (both write review records)

#### Scenario: Find all readers of moves table
- **WHEN** calling `Breakdex::Registry.contracts_reading(:moves_table)`
- **THEN** result includes `MoveLibrary`, `FlashcardReview`, `FlowGraph`, `Analytics`, and `SyncInfrastructure`

### Requirement: Safe-change annotations
Components SHALL support a `safe_change` declaration that documents what can be changed without risk. This information SHALL be included in the contract and CLI output.

#### Scenario: Annotate safe changes
- **WHEN** `StatsScreen` declares `safe_change "UI layout changes are isolated — no other screen imports stats widgets"`
- **THEN** `StatsScreen.contract[:safe_change_notes]` includes that text

### Requirement: Failure mode annotations
Components SHALL support `failure_mode` declarations (separate from `breaks_if`) that describe what happens when the component fails, not just what causes failure.

#### Scenario: Annotate failure mode
- **WHEN** `VideoPathResolver` declares `failure_mode "Null if not initialized before first use — app crashes on video playback"`
- **THEN** `VideoPathResolver.contract[:failure_modes]` includes that text

### Requirement: Contract export as JSON
The registry SHALL provide `Breakdex::Registry.export_contracts` that returns all contracts as a JSON-serializable array of hashes.

#### Scenario: Export all contracts
- **WHEN** calling `Breakdex::Registry.export_contracts`
- **THEN** result is an array of hashes, one per registered component, valid for `JSON.generate`
