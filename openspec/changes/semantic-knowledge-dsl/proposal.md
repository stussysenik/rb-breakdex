## Why

The existing architecture DSL (`build-architecture-dsl`) maps structural relationships — what depends on what, what reads from where, what breaks if changed. But an agent building a new screen still has to read Dart source files to learn: what tokens to use, what empty state looks like, how animations behave, what every table column means, and what happens at edge cases. The DSL can answer "what depends on moves_table" but not "what happens when a move has no video?" or "what do I need to build a new screen?" The semantic knowledge layer makes every node in the architecture a **knowledge node** that can answer natural-language questions — turning the DSL from a dependency map into a reasoning engine.

## What Changes

- Extend `Component` base class with semantic primitives: `semantics`, `answers`, `when_state`, `prefer`, `invariant`
- Add new first-class DSL types: `Table`, `Token`, `Screen`, `Animation` — each registers in the same Registry and Graph
- Create `data_stores.rb`: all 20+ Drift SQLite tables with exact column schemas, field semantics, indexes, triggers, foreign keys, and concern patterns (SyncAware, Archivable, ContentAddressed, Polymorphic)
- Create `design_tokens.rb`: full color system (light/dark/mono), typography scale (IBM Carbon-based), spacing grid, depth/shadow presets, border radii — exact hex values, exact pixel sizes from Flutter source
- Create `motion.rb`: all animation durations (IBM Carbon timing), curves (productive/expressive/entrance), springs (gentle/bouncy), celebration overlay spec, pressable feedback, parallax, and accessibility kill switches
- Create `screens.rb`: every screen with route, tab/modal assignment, view modes, empty/loading/error states, interactions, and UI behavior contracts
- Create `identity.rb`: the meta-purpose layer — memory machine + movement journal facets, what questions each facet answers, how the identity composes
- Add 3 new CLI commands: `breakdex query QUESTION` (NLP-style semantic search), `breakdex what_if CONDITION` (trace condition across all components), `breakdex how_to ACTION` (trace requirements for an action)
- Extend `Graph` to trace across all new types: `blast_radius :moves_table` now chains through Table → DAO → Feature → Screen → Token
- Add verification specs that validate design tokens, table schemas, and screen routes against the actual Flutter repo

## Capabilities

### New Capabilities
- `semantic-core`: Semantic primitives on Component — `semantics`, `answers`, `when_state`, `prefer`, `invariant` methods with storage, contract export, and pattern matching for query engine
- `table-type`: New `Table < Component` DSL type with `columns`, `primary_key`, `index`, `foreign_key`, `trigger`, `concern` methods — models Drift SQLite schemas as first-class queryable nodes
- `token-type`: New `Token < Component` DSL type with `value`, `mode` methods — models design system tokens (colors, spacing, typography, depth, shadows) as registerable, verifiable nodes
- `screen-type`: New `Screen < Component` DSL type with `tab`, `modal`, `empty_state`, `loading_state`, `error_state`, `view_modes`, `overflow`, `interaction` methods — models every UI screen with behavioral contracts
- `animation-type`: New `Animation < Component` DSL type with `duration`, `curve`, `spring`, `trigger`, `respects` methods — models the motion system with accessibility-aware kill switches
- `data-stores`: All 20+ Drift tables expressed as `Table` nodes with exact schemas, field-level semantics, concern mixins, and edge-case behaviors — grounded in Flutter source
- `design-tokens`: Full design system expressed as `Token` nodes — colors (light/dark/mono/state/action), typography (6 font families, IBM Carbon scale), spacing (7-step), depth (5 levels), shadows (4 presets), radii (5 steps)
- `motion-system`: Animation vocabulary expressed as `Animation` nodes — 5 durations, 5 curves, 2 springs, celebration overlay, pressable feedback, streak burst, with `prefers-reduced-motion` and low-memory kill switches
- `screen-catalog`: All screens expressed as `Screen` nodes — 5 tab screens + 12 modal screens with routes, empty/loading/error states, view modes, and interaction patterns
- `identity-layer`: Meta-purpose module expressing Breakdex's dual identity (memory machine + movement journal) — what each facet answers, what it's composed from, how it serves the user
- `query-engine`: 3 new CLI commands — `query` (fuzzy NLP match across answers/semantics), `what_if` (condition trace across all when_state), `how_to` (action requirement trace across answers/provides/requires)
- `cross-type-graph`: Extended Graph that builds edges across Table/Token/Screen/Animation types — blast radius traces from schema change → DAO → feature → screen → token

### Modified Capabilities
- `dsl-core`: Add semantic methods (`semantics`, `answers`, `when_state`, `prefer`, `invariant`) to Component base class. Add new type subclasses to `types.rb`. **Not breaking** — additive extension, existing declarations unchanged.
- `architecture-model`: Enrich existing Feature/Service/Plugin declarations with semantic annotations (`when_state`, `answers`, `prefer`, `invariant`). **Not breaking** — existing structural declarations preserved.
- `dependency-graph`: Extend `Graph` to build edges from new type relationships (Table columns → foreign keys, Screen routes → features). **Not breaking** — existing traversal methods unchanged, new methods added.
- `cli-interface`: Add 3 new commands (`query`, `what_if`, `how_to`). **Not breaking** — existing commands unchanged.
- `contract-registry`: Extend contract export to include semantic fields (answers, states, invariants, preferences). **Not breaking** — new fields added to contract hash.

## Impact

- **New files**: `lib/breakdex/data_stores.rb`, `design_tokens.rb`, `motion.rb`, `screens.rb`, `identity.rb`, `query_engine.rb` + corresponding spec files
- **Modified files**: `lib/breakdex/component.rb` (semantic methods), `types.rb` (new subclasses), `graph.rb` (cross-type edges), `cli.rb` (new commands), `architecture.rb` (semantic annotations on existing components)
- **Dependencies**: No new gem dependencies — query engine uses stdlib string matching
- **Existing behavior**: All existing CLI commands, Registry queries, and Graph traversals continue to work unchanged
- **Verification**: New specs validate design tokens against `core/design/*.dart`, table schemas against `core/database/tables/*.dart`, screen routes against `app_router.dart`
- **Agents**: Can query `breakdex query "what happens when a move has no video?"` and get a traced, grounded answer — the moat
