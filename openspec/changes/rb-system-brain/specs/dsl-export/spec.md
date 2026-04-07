## ADDED Requirements

### Requirement: Build-time export script
The system SHALL provide a build-time export script that invokes `breakdex contracts --format json` and augments the raw contract output with graph edges from `Graph.edges`, semantic metadata (answers, states, invariants, preferences), and type-specific fields (Table columns/indexes/foreign_keys, Token values/modes/scales, Screen tabs/routes/view_modes/interactions, Animation durations/curves/springs). The script MUST be executable as a standalone command (e.g., `bundle exec rake breakdex:export` or `ruby scripts/export_dsl.rb`) without requiring the SvelteKit dev server.

#### Scenario: Full export from DSL
- **WHEN** the export script runs against a populated Registry with components, graph edges, and semantic metadata
- **THEN** it produces a complete set of JSON files in the configured output directory containing all contract data, graph edges, and type-specific semantic fields

#### Scenario: Export with no components registered
- **WHEN** the export script runs against an empty Registry
- **THEN** it produces valid but empty JSON files (empty arrays/objects) and exits with code 0

#### Scenario: Export augments contracts with graph data
- **WHEN** the export script runs and the Graph contains edges of types `depends_on`, `reads_from`, `writes_to`, `breaks_if`, and `foreign_key`
- **THEN** the graph output file includes every edge from `Graph.edges` serialized with `from`, `to`, and `type` fields
- **AND** the components output includes each component's upstream and downstream lists derived from `Graph.upstream()` and `Graph.downstream()`

### Requirement: Output file structure
The export pipeline SHALL produce separate JSON files for distinct data domains: `components.json` (all components with contracts and semantic metadata), `graph.json` (all edges plus per-component upstream/downstream), `tables.json` (Table-kind components with columns, indexes, foreign_keys, concerns, triggers), `tokens.json` (Token-kind components with values, modes, scales), `screens.json` (Screen-kind components with tabs, routes, view_modes, interactions, overflow), `animations.json` (Animation-kind components with durations, curves, springs, respects), and `system-stats.json` (aggregate counts, cluster breakdown, edge type distribution, cycle count). Each file MUST be valid JSON and independently parseable.

#### Scenario: All output files are generated
- **WHEN** the export script completes successfully
- **THEN** exactly seven files exist in the output directory: `components.json`, `graph.json`, `tables.json`, `tokens.json`, `screens.json`, `animations.json`, `system-stats.json`

#### Scenario: system-stats.json contains aggregate metrics
- **WHEN** the Registry contains 16 components across 8 clusters with 30 graph edges and 0 cycles
- **THEN** `system-stats.json` includes `{"total_components": 16, "total_clusters": 8, "total_edges": 30, "cycles": 0}` along with per-cluster component counts and per-edge-type counts

#### Scenario: Type-specific files include full semantic fields
- **WHEN** a Table component declares 5 columns, 2 indexes, 1 foreign_key, and concern `:SyncAware`
- **THEN** `tables.json` includes that component with all 5 column definitions, both indexes, the foreign_key reference, and `["SyncAware"]` in its concerns array

### Requirement: Source-line reference tagging
Each component in the export output SHALL include a `source` field containing the DSL source file path (relative to the gem root) and the line range where the component is defined. The export script MUST resolve source locations by inspecting Ruby's `Method#source_location` or `const_source_location` for each registered component class. If source location cannot be determined, the `source` field SHALL be `null` rather than omitted.

#### Scenario: Component with resolvable source location
- **WHEN** `MovesTable` is defined in `lib/breakdex/architecture.rb` starting at line 45
- **THEN** its entry in `components.json` includes `"source": {"file": "lib/breakdex/architecture.rb", "line_start": 45}` (line_end MAY be included if determinable)

#### Scenario: Component with unresolvable source location
- **WHEN** a component is defined dynamically via `Class.new` with no file association
- **THEN** its entry in `components.json` includes `"source": null`

#### Scenario: Source paths are relative to gem root
- **WHEN** the export script runs from any working directory
- **THEN** all `source.file` values are relative to the rb-breakdex gem root, not absolute filesystem paths

### Requirement: Incremental diff detection
The export pipeline SHALL support incremental diff detection by comparing the current export against the previous export. When a previous export exists, the pipeline MUST produce a `diff.json` file that lists added components, removed components, modified components (with changed fields enumerated), added/removed graph edges, and changed aggregate stats. The comparison SHALL be performed on the serialized JSON content, using deterministic key ordering to ensure stable diffs.

#### Scenario: First run with no previous export
- **WHEN** the export script runs and no previous export exists in the output directory
- **THEN** no `diff.json` is produced, and the export completes normally with all seven standard files

#### Scenario: Component added since previous export
- **WHEN** the current Registry contains a component `NewFeature` that was absent in the previous export
- **THEN** `diff.json` includes `NewFeature` in the `added_components` array

#### Scenario: Component removed since previous export
- **WHEN** the previous export contained a component `DeprecatedService` that is absent in the current Registry
- **THEN** `diff.json` includes `DeprecatedService` in the `removed_components` array

#### Scenario: Component field modified since previous export
- **WHEN** `MoveLibrary` had 3 `reads_from` targets in the previous export and now has 4
- **THEN** `diff.json` includes `MoveLibrary` in `modified_components` with `reads_from` listed as a changed field

#### Scenario: Graph edge added
- **WHEN** a new `depends_on` edge from `ScreenA` to `FeatureB` exists in the current graph but not in the previous export
- **THEN** `diff.json` includes this edge in `added_edges`

#### Scenario: Deterministic output for stable diffs
- **WHEN** the export script runs twice with no DSL changes between runs
- **THEN** all output JSON files are byte-identical, and `diff.json` reports zero changes

### Requirement: Export validation
The export pipeline SHALL validate all cross-references before writing output files. Every `depends_on`, `reads_from`, `writes_to`, `renders_with`, `edited_by`, `configured_by`, `touches`, `breaks_if`, `validated_by`, and `foreign_key` target MUST resolve to a registered component name in the Registry. If any dangling reference is found, the export script SHALL log a warning listing each unresolved reference with its source component and relationship type. The script MUST still produce output files (validation is advisory, not blocking), but SHALL set a non-zero count in `system-stats.json` under `validation_warnings`.

#### Scenario: All references resolve
- **WHEN** every edge target in the Graph corresponds to a registered component
- **THEN** the export completes with `validation_warnings: 0` in `system-stats.json` and no warning output

#### Scenario: Dangling edge detected
- **WHEN** component `ScreenX` declares `depends_on :NonExistentFeature` and no component named `NonExistentFeature` is registered
- **THEN** the export logs a warning: `"ScreenX depends_on NonExistentFeature: target not found in Registry"`
- **AND** `system-stats.json` includes `validation_warnings: 1` (or higher if multiple)
- **AND** all output files are still written successfully

#### Scenario: Foreign key references validated
- **WHEN** a Table declares `foreign_key :user_id, references: :users_table` and no `users_table` component exists
- **THEN** the export logs a warning for the unresolved foreign_key reference
- **AND** the foreign_key edge still appears in `graph.json` with the unresolved target

### Requirement: SvelteKit build pipeline integration
The export pipeline SHALL output all JSON files to `web/src/lib/data/` so that SvelteKit can import them as static data at build time. The pipeline MUST be invokable as a pre-build step in the SvelteKit project's build configuration (e.g., via a `prebuild` script in `web/package.json`). The JSON files SHALL use camelCase keys to match JavaScript conventions. The pipeline MUST also generate a `web/src/lib/data/index.ts` barrel file that re-exports typed imports of each JSON file for type-safe consumption in SvelteKit components.

#### Scenario: JSON files land in correct directory
- **WHEN** the export script completes
- **THEN** all output files exist under `web/src/lib/data/` and are importable by SvelteKit's build process

#### Scenario: Pre-build hook invokes export
- **WHEN** `npm run build` is executed in `web/`
- **THEN** the `prebuild` script runs `bundle exec rake breakdex:export` (or equivalent) before SvelteKit's build starts
- **AND** SvelteKit's build can resolve `$lib/data/components.json` and all other data files

#### Scenario: JSON keys use camelCase
- **WHEN** a component contract contains Ruby symbol keys like `:reads_from`, `:writes_to`, `:safe_change_notes`
- **THEN** the exported JSON uses `"readsFrom"`, `"writesTo"`, `"safeChangeNotes"`

#### Scenario: TypeScript barrel file is generated
- **WHEN** the export completes
- **THEN** `web/src/lib/data/index.ts` exists and exports typed references to all seven JSON data files
- **AND** each export uses the correct TypeScript type annotation matching the JSON structure

#### Scenario: Stale data does not persist
- **WHEN** a component is removed from the DSL and the export runs again
- **THEN** the previously exported JSON files are fully replaced (not merged), so the removed component does not appear in any output file
