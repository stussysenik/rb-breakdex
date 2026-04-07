## ADDED Requirements

### Requirement: Gap-driven suggestions from dependency graph analysis
The ideate engine SHALL analyze the dependency graph and semantic metadata to detect incomplete patterns — components with empty semantics, Tables without readers, Screens without routes, clusters with low coverage percentage — and surface each gap as a prioritized suggestion with a human-readable title, description, affected cluster, and severity (critical / important / nice-to-have).

#### Scenario: Component with empty semantics detected as gap
- **WHEN** the DSL export contains a component `VideoService` with no `_semantics`, no `_purpose`, and no `_answers` declared
- **THEN** the ideate engine includes a suggestion titled "Add semantic metadata to VideoService" with severity "important" and a description explaining that the component lacks discoverability in query mode

#### Scenario: Table without any readers detected as gap
- **WHEN** `asset_manifest_table` exists in the DSL export but no component declares `reads_from :asset_manifest_table`
- **THEN** the ideate engine includes a suggestion titled "Connect readers to asset_manifest_table" with severity "critical" and a description noting the orphaned table

#### Scenario: Screen without a route detected as gap
- **WHEN** a Screen component `SettingsScreen` exists but declares no `route` in its metadata
- **THEN** the ideate engine includes a suggestion with severity "important" referencing the unreachable screen

#### Scenario: Cluster with low coverage
- **WHEN** the `Arsenal` cluster has 6 components but only 2 have complete semantic metadata (semantics, purpose, answers, states)
- **THEN** the ideate engine includes a suggestion titled "Improve Arsenal cluster coverage (33%)" with severity "nice-to-have" and lists the under-documented components

### Requirement: Dependency-aware priority ranking
The ideate engine SHALL rank suggestions by impact score computed from: (a) the number of downstream components that benefit from closing the gap, (b) the blast radius of the gap (how many components break or degrade if the gap persists), and (c) the cluster completeness percentage (lower completeness = higher priority). Suggestions with higher impact scores SHALL appear first.

#### Scenario: High-downstream-count gap ranks above low-downstream-count gap
- **WHEN** `moves_table` has no writer and 8 downstream components, and `theme_config` has no writer and 1 downstream component
- **THEN** the suggestion for `moves_table` ranks higher than the suggestion for `theme_config`

#### Scenario: Blast radius amplifies priority
- **WHEN** a gap exists on `FsrsScheduler` which has 5 components declaring `breaks_if :fsrs_scheduler_unavailable`
- **THEN** the suggestion for `FsrsScheduler` receives a higher impact score than a gap on a component with zero `breaks_if` references

#### Scenario: Cluster completeness affects ranking
- **WHEN** cluster `Practice` has 20% completeness and cluster `Settings` has 80% completeness, and both have gaps of similar downstream count
- **THEN** the `Practice` cluster gap ranks higher

### Requirement: NIM-powered suggestion generation
The ideate engine SHALL send the gap list, dependency graph summary, and system statistics (cluster count, component count, table count, screen count, edge count, overall completeness percentage) to the NIM inference endpoint and return 3 to 5 prioritized suggestions. Each suggestion SHALL include: a title, a rationale referencing specific components and edges, an effort estimate (S / M / L), and a list of affected clusters.

#### Scenario: NIM returns prioritized suggestions
- **WHEN** the gap list contains 12 gaps across 4 clusters and the system has 8 clusters with 16 components
- **THEN** the NIM endpoint receives a prompt containing the gap list and graph summary, and the response is parsed into 3-5 suggestion objects each containing title, rationale, effort estimate, and affected clusters

#### Scenario: NIM unavailable falls back to local ranking
- **WHEN** the NIM API returns an error or times out after 10 seconds
- **THEN** the ideate engine SHALL fall back to the locally-computed dependency-aware ranked list (requirement 2) without LLM rationale, and display a notice that AI-powered suggestions are temporarily unavailable

#### Scenario: Effort estimate categories
- **WHEN** NIM generates a suggestion involving adding semantic metadata to a single component
- **THEN** the effort estimate SHALL be "S" (small)
- **WHEN** NIM generates a suggestion involving creating a new Screen with route, store connections, and design tokens
- **THEN** the effort estimate SHALL be "M" (medium) or "L" (large)

### Requirement: "What If" exploration
The ideate engine SHALL accept a free-text "What if I added X?" query, send it to NIM along with the full cluster structure, dependency graph, and component registry, and return a structured response containing: (a) which cluster the hypothetical component fits in, (b) which existing stores it would need, (c) which components it would depend on, (d) which components would depend on it, (e) a suggested DSL structure snippet showing the component declaration.

#### Scenario: What-if for a new screen
- **WHEN** user types "What if I added a BattleScreen for head-to-head battles?"
- **THEN** NIM returns a response placing it in the `Practice` or `Social` cluster, listing dependencies on `MoveLibrary` and `FsrsScheduler`, listing `moves_table` and `sessions_table` as required stores, identifying `FlowScreen` as a likely upstream, and providing a DSL snippet like `screen :BattleScreen do ... end`

#### Scenario: What-if for a new table
- **WHEN** user types "What if I added a leaderboard_table?"
- **THEN** NIM returns a response identifying which components would `reads_from` or `writes_to` the new table, which screens would display the data, and the suggested foreign keys

#### Scenario: What-if with invalid concept
- **WHEN** user types "What if I added quantum_entanglement_service?"
- **THEN** NIM returns a response explaining that the concept does not map to any existing cluster or pattern in the architecture, and suggests alternative framings that would fit the system

### Requirement: OpenSpec integration for pending proposals
The ideate engine SHALL read the `openspec/changes/` directory at build time, parse each change's `proposal.md` for its capabilities list, and cross-reference those capabilities against the detected gaps. Each suggestion SHALL be tagged as either "already planned" (a pending OpenSpec change addresses this gap), "partially planned" (a pending change addresses a related but not identical gap), or "new opportunity" (no existing change covers this gap).

#### Scenario: Gap covered by existing proposal
- **WHEN** a gap exists for "browse mode navigation" and `openspec/changes/rb-system-brain/proposal.md` lists `browse-mode` as a capability
- **THEN** the suggestion is tagged "already planned" with a reference to the change name `rb-system-brain`

#### Scenario: Gap with no matching proposal
- **WHEN** a gap exists for "offline sync conflict resolution" and no pending OpenSpec change mentions sync or offline capabilities
- **THEN** the suggestion is tagged "new opportunity"

#### Scenario: Partially matching proposal
- **WHEN** a gap exists for "animation performance profiling" and a pending change covers `animation-type` but not profiling
- **THEN** the suggestion is tagged "partially planned" with a note explaining the coverage gap

### Requirement: Suggestion refresh on deploy
The ideate engine SHALL regenerate suggestions on every deploy by re-running gap analysis against the freshly exported DSL state. The client SHALL cache the suggestion list in `localStorage` between sessions and invalidate the cache when the build timestamp in the exported data changes. Stale suggestions (from a previous build) SHALL NOT be displayed.

#### Scenario: New deploy invalidates cache
- **WHEN** the app is redeployed with updated DSL data and the build timestamp changes from `2026-04-06T12:00:00Z` to `2026-04-07T09:30:00Z`
- **AND** the user opens the app
- **THEN** the client discards the cached suggestions and fetches the freshly generated list

#### Scenario: Same-session cache hit
- **WHEN** the user navigates away from ideate mode and returns within the same session
- **AND** the build timestamp has not changed
- **THEN** the client serves suggestions from `localStorage` without re-fetching

#### Scenario: First visit with no cache
- **WHEN** a user opens ideate mode for the first time with no cached data
- **THEN** suggestions are fetched from the pre-generated build-time data and stored in `localStorage`

### Requirement: Tap-to-explore opens chat panel with full context
When the user taps any suggestion in ideate mode, the app SHALL open the chat panel pre-loaded with: (a) the suggestion title and rationale as the initial message, (b) the affected components and their dependency chains injected into the NIM context, (c) the cluster structure surrounding the gap. The user SHALL be able to continue the conversation to explore the suggestion deeper, and the chat SHALL maintain awareness of the ideate context throughout the thread.

#### Scenario: Tap suggestion opens contextual chat
- **WHEN** the user taps a suggestion titled "Connect readers to asset_manifest_table"
- **THEN** the chat panel opens with an initial system message containing the suggestion rationale, the `asset_manifest_table` schema, its current edges (zero readers), and the components in its cluster
- **AND** the user can type follow-up questions like "What component should read from it?" and receive answers grounded in the DSL context

#### Scenario: Chat retains ideate context across messages
- **WHEN** the user sends 3 follow-up messages after tapping a suggestion
- **THEN** each NIM request includes the original suggestion context plus the conversation history, so responses remain grounded in the specific gap being explored

#### Scenario: Chat panel shows source references
- **WHEN** NIM references a component in its response
- **THEN** the chat panel renders the component name as a tappable link that navigates to the component's detail view in browse mode
