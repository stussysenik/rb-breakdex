# Tech Stack

A comprehensive reference for every technology in the rb-breakdex project and the reasoning behind each choice. This document is for future-you and for agents who need to understand not just *what* is used but *why*.

---

## Table of Contents

- [Architecture Overview](#architecture-overview)
- [Ruby Layer](#ruby-layer)
  - [Ruby](#ruby)
  - [Thor](#thor)
  - [RSpec](#rspec)
  - [Bundler](#bundler)
  - [mise](#mise)
- [Web Layer](#web-layer)
  - [SvelteKit 5](#sveltekit-5)
  - [Svelte 5 Runes](#svelte-5-runes)
  - [Tailwind CSS v4](#tailwind-css-v4)
  - [TypeScript](#typescript)
  - [d3-force](#d3-force)
  - [Fuse.js](#fusejs)
  - [Vite 6](#vite-6)
- [Infrastructure](#infrastructure)
  - [Vercel](#vercel)
  - [adapter-vercel](#adapter-vercel)
  - [Edge Functions](#edge-functions)
  - [GitHub Webhooks](#github-webhooks)
- [AI / Inference](#ai--inference)
  - [NVIDIA NIM (primary)](#nvidia-nim-primary)
  - [GLM / BigModel (fallback)](#glm--bigmodel-fallback)
  - [OpenAI (fallback)](#openai-fallback)
  - [Provider Auto-Detection](#provider-auto-detection)
- [Data Pipeline](#data-pipeline)
  - [Ruby to JSON to SvelteKit Flow](#ruby-to-json-to-sveltekit-flow)
  - [Why No Database](#why-no-database)
- [PWA](#pwa)
  - [Service Worker](#service-worker)
  - [Web App Manifest](#web-app-manifest)
  - [Why PWA Over Native](#why-pwa-over-native)
- [Testing](#testing)
  - [RSpec (Ruby)](#rspec-ruby)
  - [svelte-check (Web)](#svelte-check-web)
  - [Future: Playwright](#future-playwright)
- [Why NOT](#why-not)

---

## Architecture Overview

rb-breakdex is a two-layer system: a **Ruby DSL** that models a breakdancing practice engine's architecture, and a **SvelteKit 5 web app** (the "System Brain") that consumes the DSL's JSON output and makes it browseable, searchable, and explorable from any device.

The core insight: the Ruby DSL IS the database. Git IS the sync layer. Vercel rebuild IS the deploy pipeline. There is no separate data store, no ORM, no migration history. The architecture declarations in Ruby are the single source of truth, and everything downstream is a derived view.

```
Ruby DSL (source of truth)
    |
    | bundle exec breakdex contracts/graph/stats --format json
    v
JSON files (interface boundary)
    |
    | transform-keys.js: snake_case --> camelCase
    v
SvelteKit 5 (static import at build time)
    |
    | adapter-vercel: SSG pages + Edge Functions
    v
Vercel CDN (browse/graph/search) + Edge (chat/ideate)
```

---

## Ruby Layer

### Ruby

**Version:** >= 3.0 (declared in `breakdex.gemspec`)

**Why:** Ruby's metaprogramming makes DSL creation natural. In this project, classes ARE architecture declarations. `method_missing`, `class_eval`, and `const_source_location` power the declarative API that lets you write things like `depends_on :moves_table` and `answers "what triggers a review?" => "FSRS scheduler"` inside component definitions.

Ruby was chosen specifically because the DSL reads like prose. The alternative -- writing architecture declarations in YAML or JSON -- would be less expressive, less composable, and harder to validate at "compile" time. Ruby gives you a full programming language disguised as a configuration format.

### Thor

**Version:** ~> 1.3

**Why:** Lightweight CLI framework with convention-over-configuration. The breakdex gem exposes 15+ commands (`clusters`, `blast_radius`, `trace`, `query`, `what_if`, `how_to`, `ask`, `explain`, `guide`, `contracts`, `graph`, `stats`, etc.) and Thor handles argument parsing, help text, and subcommand routing without the weight of a full framework. Compared to GLI or Optparse, Thor has better ergonomics for the command-per-method pattern this project uses.

### RSpec

**Version:** ~> 3.13

**Why:** DSL-friendly specs with a mature matcher library. RSpec's `describe`/`it`/`expect` syntax aligns with the project's philosophy of code-as-documentation. The matcher library handles complex assertions about the Registry, Graph, CLI output, Validator, Differ, and contract export format without custom test infrastructure.

### Bundler

**Why:** Standard Ruby dependency management. The gemspec declares a single runtime dependency (Thor) and RSpec as a development dependency. Bundler's lockfile ensures deterministic installs in the Vercel build environment, which matters because the JSON export runs during `npm run prebuild`.

### mise

**Why:** Polyglot version manager that replaces rbenv/asdf/nvm with a single tool. The project needs both Ruby (for the DSL) and Node.js (for the web app) at specific versions. mise manages both from a single `.mise.toml` configuration. The `export-dsl.sh` script activates mise if available (`eval "$(mise activate bash 2>/dev/null)"`), ensuring the correct Ruby version is used even in CI environments.

---

## Web Layer

### SvelteKit 5

**Version:** ^2.16.0 (SvelteKit package), running Svelte ^5.0.0

**Why:** Three properties made SvelteKit the clear winner over Next.js and Astro:

1. **SSG produces pure static output.** The data layer is entirely static JSON baked at build time. SvelteKit with `adapter-vercel` prerendering produces HTML/JS/CSS that Vercel serves from CDN edge. No server-side rendering needed for Browse, Graph, or Search pages.

2. **Smaller runtime than React/Next.js.** Critical for PWA caching. The entire app + JSON data is ~500KB cached. React's hydration cost and larger runtime bundle would bloat this significantly for zero benefit -- there are no complex forms, no auth flows, no server-rendered dynamic pages.

3. **Svelte 5 runes map naturally to the reactive graph visualization.** The force-directed graph needs fine-grained reactivity: simulation tick updates positions, filters toggle node visibility, selection highlights blast radius. Runes handle this without a virtual DOM diffing step.

**SvelteKit config** (`svelte.config.js`): Uses `adapter-vercel` with Node.js 22.x runtime, full prerendering (`entries: ['*']`), and HTTP error warnings (not failures) to handle optional dynamic routes gracefully.

### Svelte 5 Runes

**Why runes over Svelte 4 stores:** No boilerplate. `$state`, `$derived`, and `$effect` are compiler-verified reactive primitives that work in `.svelte.ts` modules, not just `.svelte` components. The graph visualization uses `$state` for node positions, `$derived` for filtered/highlighted subsets, and `$effect` for d3-force simulation lifecycle. With stores, each of these would require explicit subscribe/unsubscribe boilerplate and wrapping in custom store factories.

### Tailwind CSS v4

**Version:** ^4.1.0

**Why:** Utility CSS with dark theme support via CSS custom properties. The System Brain has a dark-first design (background `#09090b`, theme `#18181b` per the manifest). Tailwind v4's JIT compilation means zero unused CSS in the final bundle. Mobile-first utilities handle the responsive layout for phone-based architecture browsing. Compared to writing custom CSS, Tailwind eliminates an entire category of naming decisions and specificity conflicts.

### TypeScript

**Version:** ^5.7.0

**Why:** The JSON contract between Ruby and the web app MUST be typed. The `Component`, `GraphEdge`, `SystemStats`, and related interfaces in `src/lib/types.ts` catch schema drift at compile time. When the Ruby DSL adds a new field to `export_contracts`, the TypeScript interface must be updated -- `svelte-check` will fail if the web app tries to access a field that doesn't exist or ignores a required field.

Key interfaces that enforce the contract:

- **`Component`** -- 9 kinds (`feature`, `service`, `plugin`, `theme`, `system`, `table`, `token`, `screen`, `animation`), each with type-specific optional fields (columns for tables, values for tokens, durations/curves/springs for animations, tab/modal for screens)
- **`GraphEdge`** -- `{ from, to, type }` with 10 edge types
- **`SystemStats`** -- aggregate counts, cluster breakdowns, edge type distributions

### d3-force

**Version:** ^3.0.0 (plus d3-drag, d3-selection, d3-zoom)

**Why:** At ~30KB gzipped for the force simulation module, d3-force is minimal and composable. The graph has ~60 nodes and ~200 edges. At this scale, a full graph library is overkill:

| Library | Size (gzipped) | Verdict |
|---------|----------------|---------|
| **d3-force** | ~30KB | Minimal, composable, full rendering control |
| Cytoscape.js | ~170KB | Full graph algorithms, but duplicates what Ruby `Graph` already computes |
| vis.js | ~200KB | Canvas-only, awkward Svelte integration |

d3-force gives control over rendering: SVG nodes are rendered by Svelte components, positions are computed by the d3 simulation. This means filtering, highlighting, and blast radius visualization are just `$derived` computations over the simulation state -- no library API to fight.

The project imports four d3 modules with surgical precision:
- `d3-force` -- force simulation (forceSimulation, forceLink, forceManyBody, forceCenter)
- `d3-drag` -- node dragging interaction
- `d3-selection` -- DOM event binding for drag/zoom
- `d3-zoom` -- pan/zoom behavior on the graph SVG

### Fuse.js

**Version:** ^7.3.0

**Why:** Client-side fuzzy search that works offline. The search index (~50-100KB for 60+ components) is small enough to ship in the PWA cache. Fuse.js supports weighted keys that map to the Ruby `QueryEngine`'s scoring model:

| Search field | Weight | Rationale |
|-------------|--------|-----------|
| `answerKeys` | 3.0 | Highest signal -- matches component Q&A pairs |
| `semantics` | 2.0 | Rich natural-language descriptions |
| `stateKeys` | 2.0 | Matches behavioral conditions |
| `columnNames` | 1.5 | Table structure search |
| `routeNames` | 1.5 | Screen navigation search |
| `name` | 1.0 | Direct component name match |
| `purpose` | 1.0 | Brief purpose string |
| `cluster` | 0.5 | Low weight -- too broad for most queries |
| `kind` | 0.5 | Low weight -- useful only for type filtering |

Threshold is set to 0.4 (moderate fuzziness) with a 30-result limit. When results are poor (below threshold), the UI suggests switching to the NIM chat panel for open-ended questions.

**Why not server-side search?** It would add latency, require a running Ruby process, and break offline mode. The search corpus is small enough that client-side is strictly better.

### Vite 6

**Version:** ^6.0.0

**Why:** SvelteKit's default build tool. Vite provides fast HMR during development, tree-shaking for JSON imports (only the pages that reference `$lib/data/*.json` pay the cost), and the `@tailwindcss/vite` plugin for Tailwind v4 integration. No configuration needed beyond what SvelteKit scaffolds.

---

## Infrastructure

### Vercel

**Why:** Free tier with automatic SSL, preview deployments per PR, Edge Functions for the NIM proxy, and instant rollback. The System Brain is a single-project internal tool -- Vercel's free tier is more than sufficient. Deployed at `system.stussysenik.com`.

**Build configuration** (`vercel.json`):
- Build command: `bash scripts/export-dsl.sh && npm run build`
- Framework: `sveltekit`
- Custom headers: `Cache-Control: no-store` for `/api/*` routes (prevent caching AI responses), `must-revalidate` for `*.json` (ensure fresh data after rebuild)

### adapter-vercel

**Version:** ^6.3.3

**Why:** Replaced `adapter-static` when the project added Edge Functions for `/api/chat` and `/api/ideate`. `adapter-static` can only produce pure static files -- it cannot deploy serverless functions. `adapter-vercel` handles both: static prerendering for Browse/Graph/Search pages AND Edge Function deployment for the AI proxy endpoints.

The adapter is configured with `runtime: 'nodejs22.x'` in `svelte.config.js`. Route-level `export const config = { runtime: 'edge' }` in the API routes tells Vercel to run those specific endpoints as Edge Functions.

### Edge Functions

**Why:** The AI chat and ideation endpoints need to proxy requests to external LLM APIs. The API key must stay server-side -- it cannot be shipped to the client. Edge Functions solve this with:

- **Low latency** -- runs at CDN edge, close to the user
- **API key isolation** -- keys are Vercel environment variables, never in the client bundle
- **Streaming** -- the `/api/chat` endpoint streams SSE chunks from the LLM back to the client in real time
- **Rate limiting** -- 30 requests per IP per hour, enforced in-memory at the Edge Function level

Two Edge Function routes:
- **`/api/chat`** -- streaming architecture Q&A. Takes a message, optional context component names, and conversation history. Builds a rich system prompt from baked JSON data, forwards to the configured LLM provider.
- **`/api/ideate`** -- one-shot gap analysis. Takes detected architecture gaps, graph summary, and system stats. Returns 3-5 prioritized suggestions as a JSON array.

### GitHub Webhooks

**Why:** Push to `main` triggers a Vercel rebuild, which runs `export-dsl.sh` to regenerate JSON from the Ruby DSL, then builds the SvelteKit app with fresh data. This means git IS the sync layer. No database to update, no cache to invalidate, no webhook to a separate data service. The entire "deployment pipeline" is: push code, Vercel rebuilds, fresh architecture data is live.

---

## AI / Inference

### NVIDIA NIM (primary)

**Endpoint:** `https://integrate.api.nvidia.com/v1/chat/completions`
**Model:** `nvidia/llama-3.3-nemotron-super-49b-v1` (chat), `meta/llama-3.1-70b-instruct` (ideate)
**Env:** `NIM_API_KEY`

**Why:** Free tier with good throughput, OpenAI-compatible API (no custom SDK needed), strong model (Llama 3.3 Nemotron) for architecture reasoning. NIM is the default provider because it has the most generous free tier for a single-user internal tool.

### GLM / BigModel (fallback)

**Endpoint:** `https://open.bigmodel.cn/api/paas/v4/chat/completions`
**Model:** `glm-4-flash`
**Env:** `GLM_API_KEY`

**Why:** Free tier, fast inference, good for structured architecture reasoning. Acts as the first fallback if NIM is unavailable. The Chinese LLM provider has surprisingly good English performance for technical queries.

### OpenAI (fallback)

**Endpoint:** `https://api.openai.com/v1/chat/completions`
**Model:** `gpt-4o-mini`
**Env:** `OPENAI_API_KEY`

**Why:** If you prefer OpenAI, set the env var and it works. Any OpenAI-compatible endpoint also works via `INFERENCE_API_KEY` + `INFERENCE_ENDPOINT`.

### Provider Auto-Detection

The system uses zero-config provider detection. Set one environment variable and it works:

**Ruby layer** (`lib/breakdex/inference.rb`):
```
NIM_API_KEY (nvapi- prefix check) --> GLM_API_KEY --> OPENAI_API_KEY --> INFERENCE_API_KEY
```

**Edge Function layer** (`/api/chat`, `/api/ideate`):
```
NIM_API_KEY --> GLM_API_KEY --> OPENAI_API_KEY --> INFERENCE_API_KEY
```

Both layers detect in the same priority order. The Ruby layer has a special case: if the provided API key starts with `nvapi-`, it assumes NIM regardless of which env var it came from.

All providers use the OpenAI chat completions API format. No provider-specific SDK is needed -- raw `net/http` in Ruby, raw `fetch` in the Edge Functions.

---

## Data Pipeline

### Ruby to JSON to SvelteKit Flow

The data pipeline is a build-time transformation with a clear interface boundary:

```
architecture.rb (Ruby DSL source files)
        |
        | bundle exec breakdex contracts --format json
        | bundle exec breakdex graph --format json
        | bundle exec breakdex stats --format json
        v
  components.json    graph.json    system-stats.json
        |
        | transform-keys.js: snake_case --> camelCase
        v
  src/lib/data/components.json   (Component[])
  src/lib/data/graph.json        (GraphData: edges + cycles)
  src/lib/data/system-stats.json (SystemStats)
        |
        | SvelteKit imports $lib/data/*.json at build time
        | Vite tree-shakes: only pages that reference a JSON file pay the cost
        v
  Static HTML/JS/CSS + Edge Functions --> Vercel CDN
```

**`export-dsl.sh`** orchestrates this pipeline:
1. Activates mise for Ruby version management (if available)
2. Falls back gracefully if Ruby is unavailable -- uses pre-committed fixture JSON files
3. Runs `bundle check` (skips install if lock is fresh)
4. Exports three JSON files from the Ruby DSL
5. Validates each file is valid JSON (Node.js primary, Python fallback)
6. Runs `transform-keys.js` to convert snake_case keys to camelCase

**`transform-keys.js`** is a recursive key transformer. It reads each JSON file, converts all object keys from Ruby's `snake_case` convention to JavaScript's `camelCase` convention, and writes the file back. This keeps the Ruby DSL idiomatic Ruby and the TypeScript frontend idiomatic JavaScript, with a mechanical transformation at the boundary.

### Why No Database

The DSL IS the database. This is a deliberate architectural decision, not a shortcut.

A database would be a stale copy of the DSL. It would introduce:
- **Schema migrations** -- every time the DSL adds a field, the database schema must be updated
- **Sync conflicts** -- the DSL and the database could disagree
- **Stale caches** -- reads from the database could return outdated architecture state
- **Operational complexity** -- backups, connection pooling, credential management

Instead: Ruby files are the source of truth. Git provides version history. `breakdex contracts --format json` is a deterministic function from Ruby source to JSON. Vercel rebuild is the "sync." The entire category of data-layer bugs is eliminated.

---

## PWA

### Service Worker

**File:** `web/src/service-worker.ts`

**Strategy:** Cache-first for static assets, network-skip for API calls.

- **Install:** Pre-cache ALL build assets (JS/CSS bundles) and static files (JSON data, icons, manifest) using SvelteKit's `build` and `files` arrays
- **Activate:** Purge old caches from previous versions (keyed by `version` from `$service-worker`)
- **Fetch:** Cache-first for GET requests to the app origin. API routes (`/api/*`) are excluded from caching -- chat and ideate endpoints need real network.
- **Update:** Listens for `SKIP_WAITING` messages from an UpdatePrompt component to activate new service worker versions

**Why:** A breakdancer can open the app on their phone while commuting and browse the full architecture offline. Pages, graph JSON, search index, and all static assets are served from cache.

### Web App Manifest

**File:** `web/static/manifest.json`

Configured for "Add to Home Screen" with:
- `display: "standalone"` -- no browser chrome, native app feel
- Dark theme colors (`#09090b` background, `#18181b` theme)
- Three icon sizes (192px, 512px, 512px maskable)

### Why PWA Over Native

The primary use case is browsing architecture on a phone. No native features needed (no camera, no push notifications, no Bluetooth). PWA gives:
- **Instant deployment** -- no app store review cycle
- **Cross-platform** -- one codebase, works on iOS and Android
- **Offline-first** -- service worker caches everything needed for browse/graph/search
- **Zero install friction** -- open URL, add to home screen, done

The entire app + JSON data fits in ~500KB cached. A native app would be 10-50x larger for the same functionality.

---

## Testing

### RSpec (Ruby)

**Test files:** 9 spec files covering the core DSL engine:
- `cli_spec.rb` -- Thor command output and argument handling
- `component_spec.rb` -- base component DSL methods
- `contracts_spec.rb` -- JSON export format validation
- `differ_spec.rb` -- architecture change detection
- `graph_spec.rb` -- directed graph, edge types, blast radius, cycle detection
- `registry_spec.rb` -- component registration and search
- `subclasses_spec.rb` -- type-specific DSL (Table, Token, Screen, Animation)
- `validator_spec.rb` -- architecture invariant checking
- `verification_spec.rb` -- contract verification

### svelte-check (Web)

TypeScript type checking across the entire SvelteKit codebase. Run via `npm run check`. Catches:
- Schema drift between Ruby JSON output and TypeScript interfaces
- Incorrect prop types in Svelte components
- Missing or mistyped imports

### Future: Playwright

E2E testing for the web app. Not yet implemented. Would cover:
- Browse navigation between clusters and components
- Graph rendering and interaction (filter, click, zoom)
- Search result ranking
- Chat streaming (with mocked API responses)
- Offline mode via service worker

---

## Why NOT

### Why not Next.js?

Heavier runtime, React hydration cost, no benefit for static data. The System Brain has no complex forms, no auth, no server-rendered dynamic pages -- the areas where React's ecosystem advantage matters most. SvelteKit's smaller runtime is a genuine advantage for PWA caching.

### Why not Astro?

Less client-side interactivity. The graph visualization needs rich, reactive client-side behavior (drag, zoom, filter, highlight). Astro's island architecture would require wrapping the entire graph page in a framework island, losing Astro's main advantage (minimal JS by default). SvelteKit gives full interactivity without the island friction.

### Why not a database?

No. The DSL is the database. A database would be a stale copy that introduces schema migrations, sync conflicts, and operational complexity. See [Why No Database](#why-no-database).

### Why not GraphQL?

Overkill for static JSON imports. The data is baked at build time via `$lib/data/*.json`. There is no runtime query resolution, no field selection, no pagination. GraphQL would add a schema definition layer, a resolver layer, and a client library for zero benefit. `import { components } from '$lib/data'` is simpler and faster.

### Why not Cytoscape.js or vis.js?

Bundle size. At ~60 nodes and ~200 edges, the graph is small. d3-force (~30KB) gives full rendering control without the weight of Cytoscape (~170KB) or vis.js (~200KB). The Ruby `Graph` engine already computes blast radius, cycles, and edge classifications -- a full client-side graph algorithm library would duplicate that work.

### Why not a custom LLM provider SDK?

All supported providers (NIM, GLM, OpenAI) use the OpenAI chat completions API format. Raw `net/http` in Ruby and raw `fetch` in TypeScript are simpler, have zero dependencies, and make provider switching trivial. A SDK would add a dependency for no abstraction benefit.
