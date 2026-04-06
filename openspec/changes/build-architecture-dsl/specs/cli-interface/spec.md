## ADDED Requirements

### Requirement: clusters subcommand
The CLI SHALL provide `breakdex clusters` that lists all clusters with their type (spine/plugin/island/cross-cutting) and component count.

#### Scenario: List clusters
- **WHEN** running `breakdex clusters`
- **THEN** output lists all 8 clusters: Arsenal (spine), ReviewEngine (spine), FlowGraph (plugin), Analytics (island), SyncInfrastructure (cross-cutting), DesignSystem (cross-cutting), NativeBridge (plugin), Experimental (island)

### Requirement: components subcommand
The CLI SHALL provide `breakdex components` that lists all registered components with their kind (feature/service/plugin/theme) and cluster. It SHALL accept `--kind` to filter by kind and `--cluster` to filter by cluster.

#### Scenario: List all components
- **WHEN** running `breakdex components`
- **THEN** output lists every registered component with name, kind, and cluster

#### Scenario: Filter by kind
- **WHEN** running `breakdex components --kind service`
- **THEN** output lists only components inheriting from `Breakdex::Service`

### Requirement: blast-radius subcommand
The CLI SHALL provide `breakdex blast-radius <target>` that outputs the blast radius for the given target. Output SHALL distinguish between directly-declared risks (`breaks_if`) and transitively-discovered dependencies.

#### Scenario: Query table blast radius
- **WHEN** running `breakdex blast-radius moves_table`
- **THEN** output shows components that read/write moves_table and components with explicit `breaks_if` mentioning it, with direct risks listed first

### Requirement: trace subcommand
The CLI SHALL provide `breakdex trace <component>` that shows the full upstream and downstream dependency chain for a named component.

#### Scenario: Trace a screen
- **WHEN** running `breakdex trace FlashcardReviewScreen`
- **THEN** output shows upstream dependencies (FsrsScheduler, moves_dao, etc.) and downstream effects (stats reads review data, etc.)

### Requirement: contracts subcommand
The CLI SHALL provide `breakdex contracts` that outputs the component/contract registry as a table. It SHALL accept `--format` with values `table` (default) and `json`.

#### Scenario: JSON output for agents
- **WHEN** running `breakdex contracts --format json`
- **THEN** output is valid JSON with an array of objects containing name, kind, owns, reads, writes, failure_modes, and safe_change_notes

### Requirement: Exit codes
The CLI SHALL exit with code 0 on success. Unknown subcommands SHALL exit with code 1 and print usage help.

#### Scenario: Unknown command
- **WHEN** running `breakdex unknown-thing`
- **THEN** exit code is 1 and output includes available commands
