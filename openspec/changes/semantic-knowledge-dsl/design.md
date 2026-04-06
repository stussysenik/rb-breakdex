## Context

The `breakdex` gem (v0.1.0) currently models the breakdex-flutter architecture as a Ruby DSL with 5 component types (Feature, Service, Plugin, Theme, System), a Registry, a dependency Graph, and a CLI with 5 commands. The architecture is structurally complete (8 clusters, ~16 components) but semantically thin — it maps what depends on what, but cannot answer "what happens when a move has no video?" or "what design tokens does a new screen need?"

The breakdex-flutter app has: 20+ Drift SQLite tables (schema v14), a tokenized design system (OKLCH colors, IBM Carbon typography, 5 font families), an IBM Carbon-based motion system (5 durations, 5 curves, 2 springs), 17 screens (5 tab + 12 modal), and 100+ Riverpod providers. None of this is captured in the current DSL.

The goal is to make the DSL a **semantic knowledge base** — every node answers questions, describes edge-case behaviors, and carries enough meaning that an agent or human can query it naturally and get grounded, traced answers.

## Goals / Non-Goals

**Goals:**
- Extend Component with semantic primitives (`semantics`, `answers`, `when_state`, `prefer`, `invariant`) that enable natural-language querying
- Add 4 new DSL types (Table, Token, Screen, Animation) that register in the same Registry/Graph
- Model all 20+ Drift tables with exact column schemas, types, defaults, indexes, FKs, and semantic descriptions
- Model the full design system with exact hex values, pixel sizes, font names from Flutter source
- Model the motion system with exact durations, curves, springs, and accessibility kill switches
- Model all 17 screens with routes, tab/modal assignment, view modes, and empty/loading/error states
- Add 3 CLI commands (`query`, `what_if`, `how_to`) for semantic querying
- Extend Graph to trace across all types — blast_radius chains from Table → Feature → Screen → Token
- Verify expanded DSL against actual Flutter repo via RSpec

**Non-Goals:**
- AI/ML-based NLP — query engine uses deterministic string matching and graph traversal, not an LLM
- Generating Flutter code from the DSL — the DSL describes, it doesn't generate
- Replacing the Flutter source files — the DSL is a queryable mirror, not a replacement
- Full natural language understanding — queries must roughly match declared `answers` keys and `when_state` conditions
- Modeling every Riverpod provider individually — providers are referenced as symbols, not as DSL nodes

## Decisions

### D1: New types as Component subclasses (not standalone classes)

**Decision:** Table, Token, Screen, Animation all inherit from Component.

**Why:** They get automatic registration in Registry, automatic edge building in Graph, and all existing CLI commands work on them. `breakdex components --kind table` just works. `blast_radius` traces through them.

**Alternative considered:** Standalone classes with a separate registry. Rejected because it would fragment the graph — a table change wouldn't trace to a screen without custom bridging code.

### D2: Semantic methods on Component base class (not mixins)

**Decision:** Add `semantics`, `answers`, `when_state`, `prefer`, `invariant` directly to Component.

**Why:** Every node type benefits from semantic annotation. Mixins would add complexity (include ordering, method resolution) for zero benefit since all types need all methods. Keeping it on the base class means existing architecture.rb components can be enriched incrementally.

**Alternative considered:** Concern modules mixed into specific types. Rejected — the semantic layer is universal, not type-specific.

### D3: Query engine as fuzzy string matching + graph traversal

**Decision:** The `query` command tokenizes the input, matches against `_answers` keys, `_semantics` text, `_states` conditions, and `_invariants` descriptions using word overlap scoring. No external NLP library.

**Why:** The DSL has ~50-100 declared answers and ~50 when_state conditions. At this scale, fuzzy string matching (lowercase, split on whitespace/punctuation, score by word overlap) is sufficient and fast. Adding an NLP dependency would bloat the gem for marginal improvement.

**Scoring algorithm:**
1. Tokenize query into words, strip stop words
2. For each component, score against: answers keys (3x weight), semantics text (2x weight), purpose text (1x weight), when_state condition names (2x weight)
3. Return top-N matches with trace paths through the Graph
4. `what_if` is simpler: exact match on `_states` keys across all components
5. `how_to` scans `_answers` keys and `_provides` symbols for action keywords

**Alternative considered:** Using a vector similarity library (e.g., ruby-openai embeddings). Rejected — adds external dependency, network calls, and latency for a small corpus where keyword matching works.

### D4: Column definitions as method blocks (not hashes)

**Decision:** Table columns use a block DSL with method_missing:

```ruby
columns do
  id         :text, primary_key: true
  name       :text, not_null: true, min_length: 1
  video_path :text, nullable: true
end
```

**Why:** Reads like a schema definition. Column names are method calls that record metadata. This matches the existing DSL style (declarative method calls on class level).

**Alternative considered:** Hash syntax `columns id: { type: :text, pk: true }`. Rejected — verbose, less readable, doesn't match the rest of the DSL's style.

### D5: Layered file structure (not one monolith)

**Decision:** Six new files under `lib/breakdex/`:
- `data_stores.rb` — all Drift table definitions
- `design_tokens.rb` — colors, typography, spacing, depth, shadows
- `motion.rb` — durations, curves, springs, animation specs
- `screens.rb` — all screens with routes and UI behavior
- `identity.rb` — meta-purpose and facet composition
- `query_engine.rb` — query/what_if/how_to logic

**Why:** Each file maps to a mental model section (like portfolio-forever's 12 sections). Files are independently readable. An agent can load just `data_stores.rb` if it only needs table context.

**Alternative considered:** Everything in architecture.rb. Rejected — architecture.rb is already 341 lines. Adding 20 tables, 17 screens, full design tokens, and motion would make it 2000+ lines.

### D6: Concern pattern for table behaviors

**Decision:** Reusable table concerns (SyncAware, Archivable, ContentAddressed, Polymorphic) as named symbols that annotate Tables. The concern definitions live at the top of data_stores.rb and document the shared behavior pattern.

**Why:** Multiple tables share the same patterns (6 tables are SyncAware, 2 are Archivable, 2 are ContentAddressed). DRY for documentation, and agents can query "which tables are SyncAware?"

**Implementation:** Concerns are stored as symbols on each Table class. A `Registry.tables_with_concern(:sync_aware)` query method enables filtering. Concerns are not Ruby modules — they're semantic annotations.

### D7: Cross-type Graph edges

**Decision:** Extend Graph's `build_edges` to recognize Table→Feature, Screen→Feature, Token→Screen relationships:
- Table `foreign_key` references create edges
- Screen `reads_from` / `renders_with` create edges to Features
- Token `renders_with :every_screen` creates edges to all Screen nodes
- Animation `renders_with` creates edges to specific Screens

**Why:** This is what makes `blast_radius :moves_table` trace all the way to `MoveListScreen` and `VisualLanguage`. Without cross-type edges, the new types would be isolated islands.

## Risks / Trade-offs

**[Semantic drift]** DSL descriptions diverge from actual Flutter behavior after refactors.
→ Mitigation: Verification specs check table columns, routes, and token values against Flutter source. Run `rspec spec/breakdex/verification_spec.rb` as part of CI. Structural verification (file exists, column exists) catches 80% of drift.

**[Query quality]** Fuzzy string matching returns irrelevant results for vague queries.
→ Mitigation: Score threshold — only return matches above 0.3 similarity. Show "No matches. Try: breakdex what_if <condition>" for zero-result queries. The declared `answers` vocabulary guides users toward well-supported queries.

**[Maintenance burden]** 6 new files, 20+ table definitions, 17 screen definitions to keep in sync.
→ Mitigation: Verification specs are the safety net. Tables and screens change infrequently (schema v14 after 14 migrations over the project lifetime). Design tokens change even less often.

**[Scope creep into code generation]** Temptation to make the DSL generate Flutter boilerplate.
→ Mitigation: Explicitly a non-goal. The DSL describes and queries, it does not generate. This boundary is documented in proposal and enforced by review.

**[Graph performance]** 60+ nodes (16 existing + 20 tables + 17 screens + tokens + animations) could slow traversal.
→ Mitigation: Graph is built in-memory, O(V+E) traversal. At 60 nodes and ~200 edges, this is sub-millisecond. No optimization needed.

## Open Questions

None — all technical decisions are resolved. Proceed to specs and implementation.
