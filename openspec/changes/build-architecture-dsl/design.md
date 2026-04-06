## Context

The Breakdex ecosystem has two repositories:

- **breakdex-flutter** (`~/Desktop/breakdex-flutter`) — Production Flutter app. Drift SQLite (20 tables, schema v14), Riverpod (100+ providers), GoRouter (5 tabs), FSRS 2.0 scheduling, Supabase + Google Drive + iCloud sync, 8 native Swift plugins. v1.1.0+3.
- **breakdex** (GitHub: stussysenik/breakdex) — Original Swift/SwiftUI prototype. Core Data, 4 entities, IBM Plex Mono design system, zero external deps. Superseded.

A static `BREAKDEX_ARCHITECTURE.md` document exists capturing the full architecture in English prose with a Ruby-flavored DSL. The document is accurate but not queryable — an agent must read 1000+ lines to answer "what breaks if I change the moves table?"

This design describes a Ruby gem that makes the architecture executable.

**Constraints:**
- Must stay in sync with the actual Flutter/Swift repos — declarations should be verifiable
- Must be readable by non-Ruby-developers (the DSL is the documentation)
- Must be parseable by agents (structured output, not just pretty printing)
- Single developer, no team coordination overhead

## Goals / Non-Goals

**Goals:**
- Executable Ruby DSL that models all Breakdex clusters, entities, screens, services, and their relationships
- CLI tool that answers: "what clusters exist?", "what depends on X?", "what is the blast radius of changing Y?"
- Contract registry queryable by name, kind, or relationship
- RSpec tests that validate DSL declarations map to real files/tables in the Flutter repo
- The `lib/breakdex/architecture.rb` file should read like an architecture document

**Non-Goals:**
- Code generation (not generating Flutter/Dart code from the DSL)
- Runtime monitoring (not watching file changes or CI)
- Multi-repo federation (not pulling from both repos at runtime — the Swift repo is modeled statically)
- Exhaustive coverage of every provider (model clusters and contracts, not 100+ individual providers)
- Publishing to RubyGems (local gem, not public)

## Decisions

### 1. Pure Ruby DSL over external schema format (YAML, JSON, TOML)

Ruby DSL reads like English and executes as code. A YAML file would be more portable but less expressive — you can't compute blast radius from YAML without a separate interpreter. The DSL lets us define `depends_on`, `breaks_if`, and `blast_radius` as first-class methods that build a graph in memory.

**Alternative considered:** YAML + a Ruby interpreter. Rejected because it splits the model into two files (data + logic) and the YAML wouldn't read as well as architecture documentation.

### 2. Single-file architecture model over scattered per-module files

All architecture declarations live in one file: `lib/breakdex/architecture.rb`. This mirrors the "architecture document" mental model — you read one file to understand the system. Per-module files would be more modular but harder to grep and harder for agents to load as context.

**Alternative considered:** One `.rb` per cluster (`lib/breakdex/clusters/arsenal.rb`, etc.). Rejected for discoverability — the whole-system view is the primary use case.

### 3. Thor for CLI over custom argument parsing

Thor is a mature, minimal CLI framework used by Rails generators. It provides subcommands, help text, and option parsing with no boilerplate. Alternatives (Optimist, GLI) add complexity without benefit for a simple query tool.

### 4. In-memory graph over persistent database

The architecture model is small enough (~50 nodes, ~200 edges) to build in memory on every invocation. No need for SQLite or a graph database. `require 'breakdex'` builds the graph; queries traverse it.

### 5. Verification via RSpec + path existence checks

Tests validate that DSL declarations point to real artifacts:
- `routes "/moves"` → check that `app_router.dart` contains `/moves`
- `depends_on :moves_table` → check that `tables/moves.dart` exists
- `file "ios/Runner/VisionMLPlugin.swift"` → check file exists in Flutter repo

This keeps the DSL honest without requiring runtime introspection of the Flutter app.

## Risks / Trade-offs

**[Staleness]** The DSL will drift from the Flutter repo as the app evolves.
→ Mitigation: RSpec tests that verify file/table/route existence. CI can run `rspec` on the architecture gem. A failing test means the architecture model needs updating.

**[Incomplete model]** 100+ Riverpod providers are not individually modeled — only cluster-level dependencies.
→ Mitigation: This is intentional. The DSL models contracts and blast radius, not implementation details. Individual provider changes rarely affect the architecture.

**[Ruby dependency]** The developer's primary stack is Flutter/Dart, not Ruby.
→ Mitigation: Minimal Ruby — no metaprogramming magic, no monkey-patching, no gems beyond Thor. The DSL reads like English with Ruby syntax.

**[CLI invocation overhead]** Every CLI call loads the full model (~50 nodes).
→ Mitigation: Load time is negligible for this size. No optimization needed.
