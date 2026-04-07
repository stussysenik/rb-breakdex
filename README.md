# rb-breakdex

**Architecture as a program, not a document.**

A Ruby DSL that models the [Breakdex](https://github.com/stussysenik/breakdex-flutter) Flutter app's entire architecture as a machine-readable, queryable specification. Think of it as an architecture knowledge graph that agents and humans can traverse, question, and reason about -- backed by a SvelteKit web app for visual exploration.

Two layers:
1. **The Ruby gem + CLI** -- terminal-first interface for querying the architecture
2. **The System Brain** -- a SvelteKit 5 web app at [brain.breakdex.stussysenik.com](https://brain.breakdex.stussysenik.com) for browsing, graphing, and ideating (also available at [web-senik.vercel.app](https://web-senik.vercel.app))

---

## Table of Contents

- [What is rb-breakdex?](#what-is-rb-breakdex)
- [Why this exists](#why-this-exists)
- [Quick Start](#quick-start)
- [The Ruby Gem (CLI)](#the-ruby-gem-cli)
- [The System Brain (Web App)](#the-system-brain-web-app)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Deployment](#deployment)
- [Tech Stack](#tech-stack)
- [License](#license)

---

## What is rb-breakdex?

Breakdex is a breakdancing practice engine -- a mobile app that records moves, schedules spaced-repetition reviews, maps move-to-move transitions, and tracks mastery over time. The Flutter app has 8 architecture clusters, 20 database tables, 100+ Riverpod providers, and multi-provider cloud sync. It is nontrivial.

**rb-breakdex** is not the app. It is a Ruby DSL that describes the app's architecture as structured data: components, dependencies, contracts, blast radii, semantic metadata, invariants, and gaps. Every cluster, service, screen, table, token, and animation is registered in the DSL with its relationships explicitly declared.

This is not code generation. The DSL does not produce Dart code. It produces **knowledge** -- a queryable graph that answers questions like:

- "What breaks if I change the moves table schema?" (`breakdex blast_radius moves_table`)
- "What does the FSRS scheduler depend on?" (`breakdex trace FsrsScheduler`)
- "How do I add a new section to the app?" (`breakdex how_to "add a new section"`)
- "Explain the sync flow end-to-end." (`breakdex ask "explain the sync flow"`)

The DSL is the single source of truth. If a component is not in the DSL, it does not exist in the architecture model.

---

## Why This Exists

Architecture documentation rots. Code comments go stale. Wikis get abandoned. Diagrams on whiteboards get photographed once and never updated. The bigger the system, the faster the documentation diverges from reality.

**rb-breakdex makes architecture a program.** Not a document you read -- a program you run.

Three problems it solves:

1. **Queryability.** Instead of reading a 500-line markdown file to find what depends on the sync engine, you run `breakdex trace SyncEngine` and get the answer in milliseconds.

2. **Blast radius analysis.** Before changing a table schema or refactoring a service, you ask the DSL what will break. It traces direct and transitive dependencies and tells you exactly which components are at risk.

3. **Agent grounding.** AI agents (Claude, GPT, NIM) can read the DSL's JSON export to make grounded suggestions about what to build next. Instead of hallucinating architecture from partial context, they work from the complete dependency graph. The Ideate mode in the web app uses this to surface gaps and prioritize work.

The philosophy: if the architecture is a program, it can be tested, versioned, diffed, and queried. It evolves with the codebase instead of drifting away from it.

---

## Quick Start

### Terminal (Ruby CLI)

```bash
bundle install
bundle exec breakdex clusters
bundle exec breakdex stats
bundle exec breakdex blast_radius moves_table
```

### Web App (local dev)

```bash
cd web
npm install
npm run dev
```

The web app runs at `http://localhost:5173` by default. The build step automatically exports fresh DSL data from the Ruby gem.

---

## The Ruby Gem (CLI)

The gem is built on [Thor](https://github.com/rails/thor) and exposes the full architecture through a set of CLI commands. Install with `bundle install`, run with `bundle exec breakdex`.

### Exploration Commands

| Command | Description |
|---------|-------------|
| `breakdex clusters` | List all 8 architecture clusters (Arsenal, ReviewEngine, FlowGraph, Analytics, SyncInfrastructure, DesignSystem, NativeBridge, Experimental) with their type and component count |
| `breakdex components` | List all registered components |
| `breakdex components --kind service` | Filter components by kind (feature, service, plugin, theme, system) |
| `breakdex components --cluster Arsenal` | Filter components by cluster |
| `breakdex tables` | List all database table nodes with column counts |
| `breakdex tokens` | List all design token nodes with value counts |
| `breakdex screens` | List all screen nodes with tabs and routes |
| `breakdex stats` | System statistics -- total components, tables, screens, edges, clusters, cycles |

### Dependency Analysis

| Command | Description |
|---------|-------------|
| `breakdex blast_radius moves_table` | Show what breaks if you change `moves_table` -- separates direct risk (explicit `breaks_if`) from transitive risk (reads/writes/depends) |
| `breakdex trace FsrsScheduler` | Show upstream and downstream dependencies for a component |
| `breakdex graph` | Export the full dependency graph with cycle detection |
| `breakdex validate` | Validate all cross-references in the architecture -- catches dangling dependencies |

### Semantic Queries

| Command | Description |
|---------|-------------|
| `breakdex query "spaced repetition"` | Fuzzy semantic search across all components, matching on purpose, semantics, and answers |
| `breakdex what_if "table schema changes"` | Trace a condition across all components to see declared behaviors |
| `breakdex how_to "add a new section"` | Find implementation guidance declared by components, including invariants and preferences |

### LLM-Powered Commands

| Command | Description |
|---------|-------------|
| `breakdex ask "explain the sync flow"` | Ask the architecture a question via LLM inference (NIM/GLM/OpenAI). Streams the response by default |
| `breakdex explain "FSRS scheduling"` | Get an end-to-end explanation of a concept, tracing through components, tables, and providers |
| `breakdex guide "add cloud backup"` | Get a step-by-step implementation guide grounded in the existing architecture |

### Export Formats

Most commands support `--format json` for machine-readable output:

```bash
breakdex contracts --format json   # Full component registry with all semantic metadata
breakdex graph --format json       # Dependency edges and detected cycles
breakdex stats --format json       # System-level statistics
breakdex validate --format json    # Validation results
```

The JSON export is what powers the System Brain web app.

---

## The System Brain (Web App)

The System Brain is a SvelteKit 5 web application at `web/` that makes the DSL browseable, searchable, and explorable from any device. It deploys to [system.stussysenik.com](https://system.stussysenik.com).

### Five Modes

**Dashboard** -- System-level overview. Component counts, cluster breakdown, edge type distribution, cycle detection status. The landing page that tells you the shape of the architecture at a glance.

**Browse** -- Navigate clusters, components, tables, screens, tokens, and animations with linked cross-references. Drill from a cluster into its components, from a component into its dependencies, from a table into its columns. Every node links to its neighbors.

**Graph** -- Interactive force-directed dependency graph powered by d3-force. Filter by cluster or edge type. Click a node to highlight its blast radius. See the architecture as a living network, not a flat list.

**Query** -- Smart search bar backed by a pre-indexed JSON dataset for instant client-side lookups, plus a NIM-powered chat panel for complex questions. Ask "what reads from the moves table?" and get a grounded answer.

**Ideate** -- Gap-driven suggestions engine. Reads declared gaps from the DSL, cross-references the dependency graph, and uses NIM to generate prioritized recommendations for what to build next -- with effort estimates and "what if" exploration.

### Mobile-First PWA

The System Brain is a Progressive Web App. Browse and Graph modes work offline with cached JSON data. Install it on your phone and explore the architecture on the go.

---

## Architecture

```
                    Single Source of Truth
                           |
                    ┌──────┴──────┐
                    │  Ruby DSL   │
                    │  (lib/)     │
                    └──────┬──────┘
                           │
                  bundle exec breakdex
                  contracts --format json
                  graph --format json
                  stats --format json
                           │
                    ┌──────┴──────┐
                    │  JSON files │
                    │  (web/src/  │
                    │   lib/data/)│
                    └──────┬──────┘
                           │
                    ┌──────┴──────┐
                    │  SvelteKit  │
                    │  SSG build  │
                    └──────┬──────┘
                           │
                    ┌──────┴──────┐
                    │   Vercel    │
                    │   CDN +     │
                    │   Edge Fns  │
                    └─────────────┘
```

Key design decisions:

- **The DSL IS the database.** There is no traditional database. The Ruby gem exports structured JSON at build time. SvelteKit imports it as static data. Git is the sync layer.
- **Build-time data pipeline.** `web/scripts/export-dsl.sh` runs the Ruby CLI commands and writes JSON into `web/src/lib/data/`. This runs automatically as part of `npm run build` via the `prebuild` script.
- **Edge Functions for LLM.** The `/api/chat` and `/api/ideate` routes deploy as Vercel Edge Functions that proxy requests to NIM, keeping API keys server-side.
- **Static everything else.** Dashboard, Browse, Graph, and Query pages are prerendered at build time. No server-side rendering, no database queries at runtime.

---

## Project Structure

```
rb-breakdex/
├── bin/
│   └── breakdex              # CLI entrypoint
├── lib/
│   └── breakdex/
│       ├── architecture.rb   # DSL definitions (clusters, components, relationships)
│       ├── cli.rb            # Thor CLI commands
│       ├── component.rb      # Component model and contract system
│       ├── data_stores.rb    # Table node type
│       ├── design_tokens.rb  # Token node type
│       ├── differ.rb         # Architecture diff engine
│       ├── graph.rb          # Directed dependency graph with cycle detection
│       ├── identity.rb       # Component identity and naming
│       ├── inference.rb      # LLM inference (NIM/GLM/OpenAI)
│       ├── motion.rb         # Animation node type
│       ├── query_engine.rb   # Semantic search and fuzzy matching
│       ├── registry.rb       # Global component registry
│       ├── screens.rb        # Screen node type
│       ├── types.rb          # Type system and validation
│       ├── validator.rb      # Cross-reference validation
│       └── version.rb        # Gem version (0.1.0)
├── spec/                     # RSpec tests
├── web/                      # System Brain (SvelteKit 5)
│   ├── scripts/
│   │   └── export-dsl.sh    # Build-time DSL export pipeline
│   ├── src/
│   │   ├── lib/
│   │   │   ├── components/   # Svelte UI components
│   │   │   ├── data/         # Exported JSON from Ruby DSL
│   │   │   ├── stores/       # Svelte stores
│   │   │   ├── search.ts     # Client-side search engine
│   │   │   ├── gaps.ts       # Gap analysis
│   │   │   └── types.ts      # TypeScript type definitions
│   │   └── routes/
│   │       ├── browse/       # Browse mode
│   │       ├── graph/        # Graph mode
│   │       ├── query/        # Query mode
│   │       ├── ideate/       # Ideate mode
│   │       └── api/          # Edge Function routes (chat, ideate)
│   ├── DEPLOYMENT.md         # Vercel deployment guide
│   └── package.json
├── openspec/                 # Architecture change proposals
├── breakdex.gemspec
├── Gemfile
└── BREAKDEX_ARCHITECTURE.md  # Detailed architecture documentation
```

---

## Deployment

The System Brain deploys to Vercel at [system.stussysenik.com](https://system.stussysenik.com).

**Pipeline:** Push to main triggers a Vercel webhook. The build runs `scripts/export-dsl.sh` (Ruby DSL export) then `vite build` (SvelteKit SSG). Static pages deploy to CDN edge. API routes deploy as Edge Functions. If Ruby is unavailable at build time, the script falls back to pre-committed JSON fixtures.

**Rollback:** Instant via Vercel dashboard -- promote any previous deployment to production with no rebuild.

See [`web/DEPLOYMENT.md`](web/DEPLOYMENT.md) for the full deployment guide, including Vercel setup, custom domain configuration, environment variables, and verification checklists.

---

## Tech Stack

### Ruby Gem
- **Ruby** >= 3.0
- **Thor** ~> 1.3 -- CLI framework
- **RSpec** ~> 3.13 -- testing

### System Brain (Web App)
- **SvelteKit 5** -- framework (Svelte 5 with runes)
- **Tailwind CSS 4** -- styling
- **d3-force** -- dependency graph visualization
- **Fuse.js** -- client-side fuzzy search
- **Vite 6** -- build tool
- **TypeScript 5** -- type safety
- **Vercel** -- hosting (SSG + Edge Functions)

### AI / LLM
- **NVIDIA NIM** -- primary LLM inference provider
- **GLM / OpenAI** -- alternative providers

---

## License

ISC -- see [`breakdex.gemspec`](breakdex.gemspec) for details.

---

Built by [@stussysenik](https://github.com/stussysenik). A solo project exploring what happens when you treat architecture as a first-class, queryable program instead of a document that rots.
