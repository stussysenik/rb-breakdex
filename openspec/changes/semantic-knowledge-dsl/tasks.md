## 1. Semantic Core — extend Component base class

- [ ] 1.1 Add `semantics`, `answers`, `when_state`, `prefer`, `invariant` methods to `Component` in `component.rb`
- [ ] 1.2 Add `_semantics`, `_answers`, `_states`, `_preferences`, `_invariants` storage accessors
- [ ] 1.3 Wire `ensure_registered!` into all new semantic methods
- [ ] 1.4 Extend `contract` method to include semantic fields in export
- [ ] 1.5 Write RSpec tests for all semantic methods (component_spec.rb additions)

## 2. New Type System — Table, Token, Screen, Animation

- [ ] 2.1 Add `Table` class to `types.rb` with `columns` block DSL, `primary_key`, `index`, `foreign_key`, `trigger`, `concern`, column storage
- [ ] 2.2 Add `Token` class to `types.rb` with `value`, `mode`, `scale` methods
- [ ] 2.3 Add `Screen` class to `types.rb` with `tab`, `modal`, `empty_state`, `loading_state`, `error_state`, `view_modes`, `overflow`, `interaction`
- [ ] 2.4 Add `Animation` class to `types.rb` with `duration`, `curve`, `spring`, `respects`
- [ ] 2.5 Write RSpec tests for all 4 new types (types_spec.rb additions)

## 3. Registry Extensions — type-filtered queries

- [ ] 3.1 Add `tables`, `tokens`, `screens`, `animations` filter methods to Registry
- [ ] 3.2 Add `tables_with_concern`, `tab_screens`, `modal_screens` query methods
- [ ] 3.3 Add `search_answers`, `search_states`, `search_semantics` methods for query engine
- [ ] 3.4 Write RSpec tests for all new Registry methods (registry_spec.rb additions)

## 4. Graph Extensions — cross-type edges

- [ ] 4.1 Add `:foreign_key` to `ALL_EDGE_TYPES` in Graph
- [ ] 4.2 Extend `build_edges` to pull `_foreign_keys` from Table types
- [ ] 4.3 Verify `blast_radius` traces across Table → Feature → Screen chains
- [ ] 4.4 Write RSpec tests for cross-type graph traversal (graph_spec.rb additions)

## 5. Data Stores — all 20 Drift tables

- [ ] 5.1 Create `lib/breakdex/data_stores.rb` with module structure and concern definitions
- [ ] 5.2 Declare core learning tables: MovesTable, CombosTable, ComboMovesTable
- [ ] 5.3 Declare FSRS tables: FsrsCardsTable, ReviewsTable
- [ ] 5.4 Declare flow graph tables: AuraLinksTable, AuraPresetsTable
- [ ] 5.5 Declare lab/achievement tables: LabsTable, LabMovesTable, LabEntriesTable, MilestonesTable, AchievementsTable, BattleResultsTable
- [ ] 5.6 Declare deck tables: DecksTable, DeckMovesTable
- [ ] 5.7 Declare sync/asset tables: SyncLogTable, AssetManifestTable, AssetCopiesTable, SyncProvidersTable, SyncOperationsTable
- [ ] 5.8 Add semantic annotations (semantics, answers, when_missing) to all tables
- [ ] 5.9 Write RSpec tests verifying table count and column access

## 6. Design Tokens — colors, typography, spacing, depth

- [ ] 6.1 Create `lib/breakdex/design_tokens.rb` with module structure
- [ ] 6.2 Declare ColorSystem Token with all hex values (light/dark/mono/state/action)
- [ ] 6.3 Declare Typography Token with font families, type scale, weights
- [ ] 6.4 Declare Spacing Token with 7-step scale and 5-step radius
- [ ] 6.5 Declare Depth Token with z-index layers, depth levels, shadow presets
- [ ] 6.6 Add semantic annotations and answers to all tokens
- [ ] 6.7 Write RSpec tests verifying token values and access

## 7. Motion System — durations, curves, springs, celebrations

- [ ] 7.1 Create `lib/breakdex/motion.rb` with module structure
- [ ] 7.2 Declare MotionTiming Animation with 5 IBM Carbon durations
- [ ] 7.3 Declare MotionCurves Animation with curves and springs
- [ ] 7.4 Declare CelebrationOverlay Animation with particle/timing spec
- [ ] 7.5 Declare PressableFeedback Animation with scale/duration/curve spec
- [ ] 7.6 Add respects declarations for accessibility kill switches
- [ ] 7.7 Write RSpec tests verifying animation values

## 8. Screen Catalog — all 17 screens

- [ ] 8.1 Create `lib/breakdex/screens.rb` with module structure
- [ ] 8.2 Declare 5 tab screens: MoveListScreen, FlashcardReviewScreen, StatsScreen, LabScreen, FlowScreen
- [ ] 8.3 Declare modal screens: CreateComboScreen, MoveDetailScreen, ComboDetailScreen, BattleScreen, VideoEditorScreen, MoveAnalysisScreen, AuthScreen
- [ ] 8.4 Declare settings screens: SettingsScreen, SyncProvidersScreen, SyncStatusScreen, FreeSpaceScreen, RecentlyDeletedScreen
- [ ] 8.5 Add when_state (empty/loading/error), view_modes, interactions to all screens
- [ ] 8.6 Add semantic annotations and answers to all screens
- [ ] 8.7 Write RSpec tests verifying screen count, tab/modal assignment

## 9. Identity Layer — meta-purpose

- [ ] 9.1 Create `lib/breakdex/identity.rb` with Identity module
- [ ] 9.2 Declare MemoryMachine and MovementJournal facets with composition
- [ ] 9.3 Declare product-level answers, invariants, and resolves_to
- [ ] 9.4 Write RSpec tests verifying identity composition

## 10. Query Engine — query, what_if, how_to

- [ ] 10.1 Create `lib/breakdex/query_engine.rb` with QueryEngine class
- [ ] 10.2 Implement tokenizer: lowercase, split, strip stop words
- [ ] 10.3 Implement scoring: answers (3x), semantics (2x), purpose (1x), states (2x)
- [ ] 10.4 Implement `query(question)` — fuzzy match + graph trace
- [ ] 10.5 Implement `what_if(condition)` — scan _states across all components
- [ ] 10.6 Implement `how_to(action)` — scan _answers + _provides
- [ ] 10.7 Write RSpec tests for scoring, matching, and all 3 commands

## 11. CLI Commands — wire query engine into Thor

- [ ] 11.1 Add `query QUESTION` command to CLI
- [ ] 11.2 Add `what_if CONDITION` command to CLI
- [ ] 11.3 Add `how_to ACTION` command to CLI
- [ ] 11.4 Write CLI spec tests for new commands

## 12. Enrich Existing Architecture — semantic annotations

- [ ] 12.1 Add semantics, answers, when_state, prefer, invariant to all existing components in `architecture.rb`
- [ ] 12.2 Wire data_stores, design_tokens, motion, screens, identity into main `breakdex.rb` require chain
- [ ] 12.3 Update verification_spec.rb to verify new types against Flutter repo

## 13. Integration & Verification

- [ ] 13.1 Run full RSpec suite — all existing tests still pass
- [ ] 13.2 Run `breakdex clusters` — includes new type counts
- [ ] 13.3 Run `breakdex components` — lists Tables, Tokens, Screens, Animations
- [ ] 13.4 Run `breakdex blast_radius moves_table` — traces to screens
- [ ] 13.5 Run `breakdex query "what happens when a move has no video?"` — returns traced answer
- [ ] 13.6 Run `breakdex what_if no_video` — returns all component behaviors
- [ ] 13.7 Run `breakdex how_to "add a move"` — returns full chain
