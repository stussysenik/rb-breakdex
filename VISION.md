# Breakdex Vision

> Software architecture is too important to live in documents that rot.

---

## Table of Contents

- [The Thesis](#the-thesis)
- [What Exists Today](#what-exists-today)
- [The Three Layers](#the-three-layers)
- [Where This Is Going](#where-this-is-going)
  - [Near-term (next 3 months)](#near-term-next-3-months)
  - [Medium-term (3-6 months)](#medium-term-3-6-months)
  - [Long-term (6-12 months)](#long-term-6-12-months)
- [Why This Matters (The Philosophy)](#why-this-matters-the-philosophy)
  - [Architecture as Code, Not Documents](#architecture-as-code-not-documents)
  - [Rich Data Structures, Not Strings](#rich-data-structures-not-strings)
  - [The DSL IS the Database](#the-dsl-is-the-database)
  - [Offline-First Knowledge](#offline-first-knowledge)
  - [Agent-Native Architecture](#agent-native-architecture)
- [How to Contribute to the Vision](#how-to-contribute-to-the-vision)

---

## The Thesis

Every non-trivial software project accumulates architectural knowledge. Where are the tables defined? What happens when a user has no data? Which screens break if this schema changes? What design tokens does a new view need?

That knowledge lives in three places today: source code (scattered across thousands of files), documents (stale within weeks of writing), and human memory (gone when people move on). AI assistants get handed wiki pages and READMEs and do their best to guess. They guess wrong often enough to matter.

**rb-breakdex makes architecture a program.** The architecture of a Flutter app is expressed as a Ruby DSL -- queryable, testable, traversable by humans and agents alike. Components declare their dependencies, their edge-case behaviors, their design constraints. Tables declare their exact column schemas. Screens declare their routes, empty states, and interaction patterns. Design tokens declare their exact hex values and pixel sizes.

If your architecture is not machine-readable, your AI assistants are guessing. This DSL eliminates guessing.

The concrete target: when you ask "what breaks if I change the moves table?", the system traces through Table to DAO to Feature to Screen to Token and gives you a precise, grounded answer -- not a heuristic, not a summary of documentation, but a traversal of declared relationships that exist as tested Ruby code.

---

## What Exists Today

### Phase 1 -- Core DSL Engine (Complete)

The foundation. A Ruby gem (`breakdex` v0.1.0) that models the breakdex-flutter app as a directed dependency graph:

- **Registry**: Central store for all architecture components. Register once, query from anywhere.
- **Component**: Base class with 5 kinds (Feature, Service, Plugin, Theme, System) organized into 8 clusters (Arsenal, ReviewEngine, FlowGraph, Analytics, SyncInfrastructure, DesignSystem, NativeBridge, Experimental).
- **Graph**: Directed dependency graph with 10 edge types (`depends_on`, `reads_from`, `writes_to`, `breaks_if`, `foreign_key`, `configured_by`, and more). Supports blast radius analysis, upstream/downstream traversal, and cycle detection.
- **CLI**: 15 commands via Thor -- `clusters`, `components`, `contracts`, `graph`, `stats`, `blast_radius`, `trace`, `query`, `what_if`, `how_to`, `ask`, `explain`, `guide`, `tables`, `tokens`, `screens`, `validate`.
- **Validator**: Cross-reference checker that validates all declared relationships resolve to real components.

### Phase 2 -- Semantic Knowledge DSL (In Progress)

The leap from dependency map to knowledge base. Four new first-class types extend `Component`:

- **Table**: Models all 20+ Drift SQLite tables with exact column schemas, types, defaults, indexes, foreign keys, triggers, and concern patterns (SyncAware, Archivable, ContentAddressed, Polymorphic).
- **Token**: Models the full design system -- OKLCH colors (light/dark/mono/state/action), IBM Carbon typography (6 font families), spacing grid (7-step), depth levels, shadows, border radii. Exact values from Flutter source.
- **Screen**: Models all 17 screens (5 tab + 12 modal) with routes, view modes, empty/loading/error states, interaction patterns, and UI behavior contracts.
- **Animation**: Models the motion system -- 5 IBM Carbon durations, 5 curves (productive/expressive/entrance), 2 springs (gentle/bouncy), celebration overlays, pressable feedback, with `prefers-reduced-motion` kill switches.

Plus semantic primitives on every component: `semantics` (what it is), `answers` (what questions it can answer), `when_state` (conditional behaviors), `prefer` (opinionated defaults), `invariant` (rules that must always hold).

A `QueryEngine` provides three modes: fuzzy semantic search (`query`), condition tracing (`what_if`), and action requirement lookup (`how_to`). An `Inference` engine connects to LLM providers (NIM, GLM, OpenAI) to answer complex natural-language questions grounded in DSL context.

### Phase 3 -- System Brain (Just Built)

A SvelteKit 5 web application at `web/` that makes the DSL browseable from any device:

- **Browse mode**: Navigate clusters, components, tables, tokens, screens, and animations with linked cross-references.
- **Graph mode**: Interactive force-directed dependency graph (d3-force) with filtering by cluster and edge type, blast radius highlighting on node selection.
- **Query mode**: Smart search bar against pre-indexed JSON + NIM-powered conversational chat via Vercel Edge Function proxy.
- **Ideate mode**: Gap-driven suggestions engine that reads declared gaps, cross-references the dependency graph, and uses NIM to prioritize what to build next.

Deployed to Vercel as a static site. PWA-enabled for offline browsing. No database -- the Ruby gem exports structured JSON at build time, and that JSON IS the data layer.

---

## The Three Layers

The system provides three complementary interfaces to the same underlying truth:

### 1. The DSL (Ruby Gem) -- Source of Truth

Human-authored Ruby files under `lib/breakdex/`. This is where architecture knowledge is declared:

```ruby
table "Drift::MovesTable" do
  cluster "Arsenal"
  purpose "Primary storage for the user's move vocabulary"

  columns do
    id         :text, primary_key: true
    name       :text, not_null: true, min_length: 1
    video_path :text, nullable: true
  end

  answers "what happens when a move has no video?" => {
    state: "placeholder thumbnail shown",
    recording: "camera opens inline",
    sync: "no asset to upload"
  }

  invariant "every move has a unique name within the user's library",
    enforced_by: "Drift UNIQUE constraint + DAO validation"
end
```

The DSL is designed to be readable by humans writing it, parseable by agents consuming it, and testable by RSpec validating it against the actual Flutter repo. It is the single source of truth -- everything else derives from it.

### 2. The CLI -- Terminal Interface

For developers who live in the terminal. Fifteen commands that query the DSL directly:

| Command | What it does |
|---|---|
| `breakdex blast_radius MovesTable` | Traces what breaks if MovesTable changes |
| `breakdex trace SyncEngine` | Shows upstream and downstream dependencies |
| `breakdex query "what happens when offline?"` | Fuzzy semantic search across all knowledge |
| `breakdex what_if "no internet"` | Traces a condition across all component states |
| `breakdex how_to "add a new screen"` | Finds the requirements and patterns for an action |
| `breakdex ask "explain the FSRS flow"` | LLM-powered answer grounded in DSL context |
| `breakdex contracts --format json` | Exports the full knowledge graph as structured JSON |
| `breakdex validate` | Checks all cross-references resolve correctly |

The CLI is the power-user interface and the machine interface. Agents call it. CI pipelines call it. Developers call it when they need a precise answer fast.

### 3. The System Brain (Web App) -- Visual Interface

For exploring the architecture visually. Browse on your phone, chat with NIM, see what to build next.

The web app consumes the same JSON that `breakdex contracts --format json` produces. It adds interactivity -- click a node in the dependency graph to see its blast radius, search across all components with instant results, ask NIM a question with the full DSL context injected automatically.

The key architectural decision: **no database**. The Ruby gem exports JSON. Git is version control. A push to main triggers a Vercel rebuild that re-exports the DSL and bakes fresh data into the static site. No schema migrations. No stale caches. No sync conflicts.

---

## Where This Is Going

### Near-term (next 3 months)

These are concrete tasks with clear definitions of done:

- **Complete the semantic-knowledge-dsl change**: All 20+ Drift tables with exact column schemas, full design system tokens with hex values and pixel sizes, motion system with all durations/curves/springs, and 17 screen definitions with routes and behavioral contracts. The DSL files (`data_stores.rb`, `design_tokens.rb`, `motion.rb`, `screens.rb`) exist but need to be completed to full coverage of the Flutter source.

- **Query engine refinement**: Better scoring for `query`, `what_if`, and `how_to` commands. Today the fuzzy string matching works but produces noisy results for broad queries. Weight tuning, stop-word expansion, and better scoring for compound queries ("what tables does the review engine read?").

- **Cross-type graph traversal**: The Graph already builds edges across types, but the traversal needs polish. A query like "what screens display data from the moves table?" should trace MovesTable -> MovesDao -> ArsenalFeature -> ArsenalScreen and return a clean answer. This path exists in the data but the CLI does not expose it as a single command yet.

- **LLM inference improvements**: Better context selection in the `Inference` engine -- today it sends up to 15 components, but the selection heuristic (keyword match + graph neighbors) could be smarter. Multi-turn conversation support so follow-up questions carry context. Provider-specific prompt optimization.

- **System Brain polish**: The SvelteKit web app is deployed but needs UX refinement -- better mobile navigation, faster search, richer component detail views, and an improved Ideate mode that surfaces more actionable suggestions.

### Medium-term (3-6 months)

These extend the system's reach beyond its current boundaries:

- **Architecture drift detection**: The DSL declares what the architecture should look like. The Flutter source code is what it actually looks like. Compare them. If the DSL says `moves_table` has 8 columns but the Drift schema file has 9, flag the drift. If a screen's route changed in `app_router.dart` but the DSL still has the old route, flag it. This turns the DSL from a static model into a living validator. RSpec specs already exist that verify DSL against Flutter source -- drift detection would make this continuous and granular.

- **Auto-DSL generation**: Parse Flutter source files (Drift table definitions, GoRouter routes, theme data) and suggest DSL declarations. Not to replace human authoring -- the semantic layer (answers, invariants, preferences) requires human knowledge -- but to bootstrap the structural layer (columns, routes, dependencies) and reduce the manual effort of keeping the DSL in sync.

- **Multi-repo support**: Today the DSL models one app (breakdex-flutter). But the pattern is general. Any Flutter/Dart project could have a companion DSL that models its architecture. A `breakdex init` command could scaffold the basic structure -- Registry, Graph, CLI -- for a new project. The gem could support multiple architecture definitions in a monorepo or across linked repos.

- **Collaborative ideation**: Multiple agents working with the DSL simultaneously, each proposing changes via OpenSpec. One agent proposes a new table, another proposes the screen that displays it, a third proposes the design tokens it needs. The DSL becomes the shared language for multi-agent collaboration.

### Long-term (6-12 months)

The full vision of what architecture-as-code enables:

- **Architecture as a service**: The breakdex gem becomes a template. Other developers install it, run `breakdex init`, and get a scaffolded DSL for their own app. The gem provides the engine (Registry, Graph, Query, Inference). The developer provides the declarations (their tables, screens, tokens, components). The CLI and web app work out of the box.

- **Agent-native development**: AI agents that read the DSL to understand the full architecture, propose changes via OpenSpec, implement the changes with full context, and update the DSL to reflect what they built. A closed loop where architecture stays in sync with code automatically. The agent does not guess what exists -- it queries the DSL. It does not guess what will break -- it runs `blast_radius`. It does not guess what patterns to follow -- it reads `how_to`.

- **The ultimate goal**: When you ask an AI to add a feature, it reads the DSL to understand every table, screen, token, and dependency in the system. It proposes changes via OpenSpec with full impact analysis. It implements with precise knowledge of which files to touch, which patterns to follow, and which invariants to preserve. It updates the DSL so the next agent (or human) inherits a complete, accurate model. Zero drift. Zero guessing. Architecture that is always in sync with reality because it is tested, validated, and enforced as code.

---

## Why This Matters (The Philosophy)

### Architecture as Code, Not Documents

Documents get stale because nobody's job is to update them. A Confluence page about your database schema is outdated by the second sprint. A README describing your design tokens drifts as soon as someone adds a color.

The DSL stays fresh because it is testable. RSpec specs validate that the DSL's declared table schemas match the actual Drift files in the Flutter repo. If someone adds a column to the Flutter source but not to the DSL, the spec fails. The architecture model is not a description of the code -- it is a testable assertion about the code.

### Rich Data Structures, Not Strings

A wiki page that says "the moves table has columns for id, name, and video_path" is documentation. A Ruby object with `.columns` returning an array of hashes with `:name`, `:type`, `:nullable`, `:primary_key` keys is knowledge. The difference matters because agents can traverse the data structure, filter it, join it with other structures, and reason over it programmatically.

Hard-coded strings require NLP to interpret. Rich data structures require only method calls. When an agent asks "what nullable columns does the moves table have?", the DSL answers with `table._columns.select { |c| c[:nullable] }` -- no language model needed, no ambiguity, no hallucination.

### The DSL IS the Database

No Postgres. No Firebase. No sync layer. The Ruby gem exports structured JSON via `breakdex contracts --format json`. Git is version control. A push to main triggers a Vercel rebuild. The web app consumes static JSON baked at build time.

This eliminates an entire category of problems: schema migrations, connection pooling, stale caches, sync conflicts, database backups, ORM configuration. The data changes when a developer edits a Ruby file and pushes to main. The "migration" is a git commit. The "backup" is git history. The "cache invalidation" is a rebuild.

This works because the dataset is small (dozens of components, not millions of rows) and the write pattern is human-authored commits, not real-time transactions. For this use case, a database would add complexity with zero benefit.

### Offline-First Knowledge

Your architecture should be accessible on a phone with no internet. The System Brain is a PWA that caches the entire knowledge graph. Browse your architecture on the subway. Review your table schemas on a plane. The structured JSON that powers the web app is small enough to cache entirely -- it is a snapshot of your architecture, not a live connection to a server.

This matters for the same reason offline-first matters in the Flutter app itself: knowledge that is only available when you have connectivity is knowledge that is unavailable exactly when you need to think deeply.

### Agent-Native Architecture

Claude, GPT, NIM, Nemotron -- they all work better when they have structured data instead of wiki pages. Every AI assistant you point at your codebase starts by trying to understand the architecture. If you give it prose, it has to parse natural language. If you give it JSON with typed fields, declared relationships, and explicit edge-case behaviors, it can reason precisely.

The DSL is designed to be consumed by agents from day one. The `Inference` engine in `lib/breakdex/inference.rb` already builds structured context from the DSL and injects it into LLM prompts. The `breakdex contracts --format json` command already produces the exact format an agent needs. The semantic annotations (`answers`, `when_state`, `invariant`) are written in a style optimized for both human readability and agent consumption.

The result: when an agent asks "what happens when a move has no video?", it gets a traced, grounded answer derived from declared knowledge -- not a guess based on scanning source files. That is the moat.

---

## How to Contribute to the Vision

This is a solo developer's project, but the architecture is designed for incremental, parallel contribution -- by future collaborators, by agents, or by the same developer working on different facets:

- **Add semantic metadata to existing components**: Every component can be enriched with `semantics`, `answers`, `when_state`, `prefer`, and `invariant` declarations. Pick a component in `lib/breakdex/architecture.rb` and add what you know about how it behaves at edge cases.

- **Define new Drift tables in the DSL**: When you add a table to the Flutter app, add a corresponding `Table` declaration in `lib/breakdex/data_stores.rb` with its column schema. The DSL should mirror the Flutter source.

- **Add screen definitions**: When a new screen ships in the Flutter app, add a `Screen` declaration in `lib/breakdex/screens.rb` with its route, tab/modal assignment, view modes, and behavioral states.

- **Propose changes via OpenSpec**: The project uses OpenSpec for structured change management. Run `openspec new change "your-change-name"` to scaffold a proposal. Every change gets a proposal, design, specs, and tasks before implementation begins.

- **Report gaps**: If the DSL does not model something the Flutter app does, that is a gap. File it. The Ideate mode in the System Brain specifically looks for gaps to suggest what to build next. Every gap reported makes the system smarter.

- **Write verification specs**: The most valuable contributions are RSpec specs that validate DSL declarations against the actual Flutter source. These are the immune system that keeps the DSL honest.

---

*rb-breakdex is an ambitious bet: that treating architecture as a first-class, testable, queryable program -- not a document -- changes how software gets built and how AI assistants understand what they are building. The DSL, the CLI, and the System Brain are three interfaces to that bet. Everything described in "What Exists Today" is running code. Everything described in "Where This Is Going" connects directly to that running code. The gap between here and there is execution, not invention.*
