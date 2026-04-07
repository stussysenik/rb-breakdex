## Context

The `breakdex` gem (v0.1.0) models the Breakdex Flutter app's full architecture as a Ruby DSL. It has 8 clusters (Arsenal, ReviewEngine, FlowGraph, Analytics, SyncInfrastructure, DesignSystem, NativeBridge, Experimental) with 16+ components, 4 semantic types (Table, Token, Screen, Animation), a directed dependency `Graph` with 10 edge types, a `QueryEngine` with fuzzy string matching, and an `Inference` engine supporting NIM/GLM/OpenAI providers. The CLI exposes 15 commands including `clusters`, `blast_radius`, `trace`, `query`, `what_if`, `how_to`, `ask`, `explain`, and `guide`.

Today, all of this knowledge is locked behind `bundle exec breakdex`. To browse the architecture, you open a terminal. To query dependencies, you type CLI commands. To chat with the LLM inference layer, you need a local Ruby environment with API keys configured.

The system brain is a SvelteKit 5 web application that consumes the DSL's structured JSON output and makes it browseable, searchable, and explorable from any device. It adds four modes (Browse, Graph, Query, Ideate) and deploys to Vercel with Edge Functions proxying the NIM API.

## Goals / Non-Goals

**Goals:**
- Consume `Registry.export_contracts` and `Graph.edges` JSON at build time as the sole data source -- no database, the DSL IS the database
- Provide Browse mode: cluster explorer, component detail, store/screen/token/animation catalogs with linked cross-references
- Provide an interactive force-directed dependency graph with filtering by cluster, edge type, and blast radius highlighting
- Provide Query mode: client-side smart search against pre-indexed JSON + NIM-powered chat via Edge Function proxy
- Provide Ideate mode: gap analysis that reads declared gaps and uses NIM to prioritize "what to build next" suggestions
- Deploy as SSG on Vercel with PWA offline support for browse/graph modes
- Automate the pipeline: push to main triggers Vercel rebuild, which runs `breakdex contracts --format json` and bakes fresh data into the static build

**Non-Goals:**
- Modifying the Ruby gem itself -- the web app is a pure consumer of existing DSL output
- Real-time data -- the data is static per deployment, not live-synced to a running Ruby process
- User authentication or multi-tenancy -- this is a single-project internal tool
- Replacing the CLI -- the web app is a complementary interface, not a replacement
- Full CMS or editing capabilities -- the DSL source files remain the single source of truth
- Mobile-native app -- PWA is sufficient for mobile access

## Decisions

### D1: SvelteKit 5 with SSG over Next.js / Astro / plain SPA

**Decision:** SvelteKit 5 in `static` adapter mode (full SSG).

**Why:** The data layer is entirely static JSON baked at build time. SvelteKit 5 with runes gives fine-grained reactivity for the graph visualization and search without a virtual DOM overhead. The `@sveltejs/adapter-static` produces pure HTML/JS/CSS that Vercel serves from CDN edge. Compared to Next.js, SvelteKit has a smaller runtime bundle (critical for PWA offline caching) and avoids React hydration cost. Compared to Astro, SvelteKit provides better client-side interactivity for the graph and chat features without island architecture friction. Svelte 5 runes (`$state`, `$derived`, `$effect`) map naturally to the reactive filtering and selection state the graph visualization needs.

**Trade-off:** Smaller ecosystem than React. Mitigated by the fact that the app has no complex form handling, no auth, and no server-rendered dynamic pages -- the areas where React's ecosystem advantage matters most.

### D2: Data pipeline -- Ruby gem to JSON to SvelteKit static data

**Decision:** A build-time script runs three Ruby commands and writes structured JSON into `web/src/lib/data/`:

1. `breakdex contracts --format json` -- produces the full component registry via `Registry.export_contracts` (name, kind, cluster, reads, writes, depends_on, breaks_if, purpose, semantics, answers, states, invariants, preferences, plus type-specific fields like columns for tables, values for tokens, routes/tabs for screens, durations/curves/springs for animations)
2. A new `breakdex graph --format json` command -- serializes `Graph.edges` as `[{from, to, type}]` and `Graph.cycles` output
3. A new `breakdex stats --format json` command -- serializes summary counts (total components, tables, screens, tokens, animations, edges, clusters)

These three JSON files become the entire data layer. SvelteKit imports them at build time via `$lib/data/*.json` and they tree-shake into only the pages that use them.

**Why:** This keeps the web app completely decoupled from the Ruby gem. The JSON contract is the interface boundary. If the gem's internal structure changes, the JSON output is the only thing that needs to stay stable. No Ruby runtime needed at deploy time -- only at build time.

**Build script location:** `web/scripts/export-dsl.sh` -- runs the three Ruby commands, validates JSON output, and copies to `src/lib/data/`.

### D3: Graph visualization -- d3-force over Cytoscape.js / vis.js

**Decision:** Use `d3-force` with a Svelte canvas/SVG renderer.

**Why:** The graph has ~60 nodes and ~200 edges (based on current `Graph.edges` count). At this scale, all three libraries perform well, so the deciding factors are bundle size, customization, and Svelte integration:

- **d3-force** (~30KB gzipped for just the force module): Minimal, composable, gives full control over rendering. Works with Svelte's reactive updates naturally -- the simulation ticks update `$state` positions, Svelte re-renders the SVG. No opinion about DOM structure.
- **Cytoscape.js** (~170KB gzipped): Full-featured graph library with layout algorithms, but most features (compound nodes, COSE layout, graph algorithms) duplicate what the Ruby `Graph` engine already computes. Overkill.
- **vis.js** (~200KB gzipped): Heavyweight, designed for large networks. Canvas-only rendering makes Svelte integration awkward.

d3-force lets us map directly from `Graph::Edge` types to visual encoding: edge color by type (depends_on, reads_from, writes_to, breaks_if, foreign_key), node color by cluster, node size by downstream count. Blast radius highlighting is a `$derived` filter on the pre-computed `Graph.blast_radius` data.

**Interaction model:**
- Click a node: show component detail panel, highlight blast radius
- Filter by cluster: toggle cluster visibility using `CLI::CLUSTER_TYPES` categories (spine, plugin, island, cross-cutting)
- Filter by edge type: toggle `Graph::ALL_EDGE_TYPES` individually
- Hover: show component name, kind, purpose tooltip

### D4: NIM proxy via Vercel Edge Functions

**Decision:** A single Edge Function at `/api/chat` proxies requests to the NIM API (or GLM/OpenAI based on server-side env config).

**Why:** The `Inference` engine's system prompt and context-building logic (`build_context`, `serialize_component`) runs in Ruby. The web app cannot execute Ruby at runtime. Instead, the Edge Function:

1. Receives the user's question + a `context_components` array (component names the client selected or the client-side search ranked highest)
2. Looks up those components from the baked JSON data (the same `contracts.json` served to the client is also available server-side)
3. Builds a context string mirroring `Inference#build_context` format -- system stats, relevant component serializations, the system prompt from `Inference#complete`
4. Forwards to NIM (or configured provider) with streaming enabled
5. Streams SSE chunks back to the client

**Provider detection mirrors `Inference::PROVIDERS`:** Check `NIM_API_KEY` first, then `GLM_API_KEY`, then `OPENAI_API_KEY`, then `INFERENCE_API_KEY` + `INFERENCE_ENDPOINT`. All stored as Vercel environment variables.

**System prompt reuse:** The Edge Function uses the same system prompt text from `Inference#complete` ("You are an expert architecture assistant for the Breakdex app..."). This is hardcoded in the Edge Function to avoid divergence -- if the Ruby prompt changes, the Edge Function prompt must be updated manually. This is acceptable because the prompt changes infrequently and both live in the same repo.

**Security:** API keys never reach the client. The Edge Function validates request shape and rate-limits by IP (Vercel built-in).

### D5: Client-side search -- pre-indexed JSON with Fuse.js

**Decision:** Build a search index at SSG time from `contracts.json` and use Fuse.js for fuzzy client-side search.

**Why:** The `QueryEngine` and `Registry` search methods (`search_semantics`, `search_answers`, `search_states`) use tokenized word overlap scoring. This is simple enough to replicate client-side. Fuse.js provides fuzzy matching with configurable keys and weights that map to the DSL's scoring model:

- `answers` keys: weight 3.0 (matching `QueryEngine#score_component`)
- `semantics` text: weight 2.0
- `purpose` text: weight 1.0
- `states` condition names: weight 2.0

The full search index is ~50-100KB for 60+ components. This is small enough to ship in the PWA cache and search entirely offline. No server round-trip for basic queries.

**For complex questions:** The search bar detects when results are poor (below threshold) and suggests switching to the NIM chat panel. This mirrors the CLI's pattern where `query` handles simple lookups and `ask` handles open-ended questions.

**Alternative considered:** Server-side search via Edge Function hitting the Ruby `QueryEngine`. Rejected -- adds latency, requires Ruby runtime, and breaks offline mode. The search corpus is small enough for client-side.

### D6: PWA offline strategy

**Decision:** Service worker with a cache-first strategy for static assets and JSON data.

**Implementation:**
- `contracts.json`, `graph.json`, `stats.json` are precached at install time (they change only on rebuild)
- All SSG pages, CSS, and JS bundles are precached
- Browse mode and Graph mode work fully offline using cached JSON
- Query mode's smart search works offline (Fuse.js against cached JSON)
- NIM chat in Query mode and Ideate mode require network -- show clear offline indicator
- On new deployment, the service worker detects updated JSON and prompts for refresh

**Why:** The primary use case for mobile access is browsing the architecture reference and exploring the dependency graph -- both purely static. Offline PWA makes this work on a phone with no connection. The chat features are inherently online-only (they hit NIM), so graceful degradation is straightforward.

### D7: Build pipeline and deployment

**Decision:** Vercel project at `system.stussysenik.com` with a custom build command.

**Build sequence:**
1. Vercel receives push webhook (or manual trigger)
2. `vercel.json` build command: `cd web && bash scripts/export-dsl.sh && npm run build`
3. `export-dsl.sh`: installs Ruby deps (`bundle install`), runs three `breakdex` commands, validates JSON, copies to `src/lib/data/`
4. `npm run build` runs SvelteKit build with `adapter-static`, producing `web/build/`
5. Vercel serves `web/build/` from CDN edge + mounts `/api/chat` Edge Function

**Vercel config:**
- Root directory: `web/`
- Build command: `bash scripts/export-dsl.sh && npm run build`
- Output directory: `build/`
- Environment variables: `NIM_API_KEY`, optionally `GLM_API_KEY`, `OPENAI_API_KEY`
- Edge Function: `web/src/routes/api/chat/+server.ts` (SvelteKit API route)

**Ruby in Vercel build:** Vercel build images include Ruby. The `export-dsl.sh` script runs `gem install bundler && bundle install` then the three export commands. This adds ~15 seconds to build time.

### D8: Route structure and page architecture

**Decision:** Five top-level routes mapping to the four modes plus a landing page:

| Route | Mode | Data Source |
|-------|------|-------------|
| `/` | Dashboard | `stats.json` + `contracts.json` summary |
| `/browse/[cluster]` | Browse | `contracts.json` filtered by cluster |
| `/browse/[cluster]/[component]` | Browse | Single component from `contracts.json` |
| `/graph` | Graph | `graph.json` + `contracts.json` for node metadata |
| `/query` | Query | `contracts.json` (Fuse.js index) + `/api/chat` |
| `/ideate` | Ideate | `contracts.json` gaps + `/api/chat` |

**Component detail pages** render all fields from `Registry.export_contracts`: purpose, semantics, dependencies (with links to other components), answers, states, invariants, preferences, plus type-specific sections (columns for tables, values for tokens, routes/tabs for screens, durations/curves/springs for animations).

**Cross-references are links:** When a component's `depends_on` lists `:moves_table`, that renders as a link to `/browse/Arsenal/moves_table`. The JSON contract includes cluster membership, so routing is deterministic.

## Risks / Trade-offs

**[Ruby in Vercel build environment]** Vercel's build images include Ruby but not guaranteed gem compatibility.
Mitigation: The breakdex gem has minimal dependencies (thor, and optionally net/http for inference). Pin Ruby version in `.ruby-version`. If Vercel Ruby becomes unreliable, fall back to a GitHub Action that exports JSON as a build artifact, then Vercel fetches it. The JSON interface boundary makes this swap trivial.

**[Context parity between Edge Function and Ruby Inference]** The Edge Function's context-building logic must mirror `Inference#build_context` and `Inference#serialize_component` but is written in TypeScript, not Ruby.
Mitigation: Both consume the same `contracts.json` structure. Write a shared test that compares Ruby `build_context` output against TypeScript `buildContext` output for the same input components. Run this in CI.

**[Stale data between deploys]** The web app shows architecture state from the last build, which could lag behind DSL changes on main.
Mitigation: GitHub webhook triggers rebuild on push. Display a "last updated" timestamp from build metadata. The DSL changes infrequently (it is a documentation/modeling layer, not application code).

**[Search quality ceiling]** Client-side Fuse.js cannot replicate the Ruby `QueryEngine`'s exact scoring behavior, especially the graph-augmented context enrichment in `Inference#find_relevant_components`.
Mitigation: Fuse.js handles the common case (keyword lookup). Complex questions route to NIM chat, which receives the same rich context that the Ruby `Inference` engine would build. The chat path is strictly better than CLI `query` for hard questions because it has LLM reasoning.

**[Bundle size with d3-force]** The graph page loads d3-force even when users only want to browse.
Mitigation: SvelteKit code-splits by route. d3-force (~30KB gzipped) only loads on `/graph`. Browse pages load zero graph dependencies.

**[NIM API cost and rate limits]** Chat and Ideate modes hit the NIM API on every message.
Mitigation: NIM free tier supports reasonable throughput for a single-user internal tool. Implement client-side message debouncing and conversation context windowing (last 10 messages). Display token count estimates before sending. If NIM limits are hit, the Edge Function returns a clear error; browse/graph/search continue working.

## Migration Plan

**Phase 1 -- Scaffold and data pipeline (no deployment):**
- Create `web/` SvelteKit 5 project with `adapter-static`
- Add two new CLI commands: `breakdex graph --format json`, `breakdex stats --format json`
- Write `export-dsl.sh` that produces the three JSON files
- Verify JSON output matches expected schema with RSpec

**Phase 2 -- Browse mode and graph:**
- Implement dashboard, cluster explorer, component detail pages
- Implement d3-force graph visualization with filtering
- Test locally with `npm run dev` consuming exported JSON
- PWA service worker with precaching

**Phase 3 -- Query and chat:**
- Implement Fuse.js search index and smart search bar
- Implement `/api/chat` Edge Function with NIM proxy
- Implement streaming chat UI
- Test with Vercel dev (`vercel dev`)

**Phase 4 -- Ideate mode and deployment:**
- Implement gap analysis and NIM-powered suggestions
- Deploy to Vercel at `system.stussysenik.com`
- Configure GitHub webhook for automatic rebuild
- Verify PWA offline behavior on mobile

**Rollback:** Each phase is independently deployable. If Phase 3 has issues, Phase 2 (browse + graph) continues working -- the chat Edge Function is the only server-side component. If the Vercel build breaks, the last successful deployment remains live (Vercel immutable deployments). Rolling back is a one-click revert in the Vercel dashboard.

## Open Questions

**OQ1: Should `breakdex graph --format json` and `breakdex stats --format json` be new CLI commands or flags on `breakdex contracts`?**
Adding them as separate commands follows the existing CLI pattern (one command per concern). Adding them as `--include-graph --include-stats` flags on `contracts` would reduce the export script to a single command. Leaning toward separate commands for clarity, but open to consolidation.

**OQ2: How should the Ideate mode source its gap data?**
The proposal mentions "reads open gaps." Currently, gaps are not explicitly modeled in the DSL -- they would need to be either declared as a new DSL primitive (e.g., `gap "no offline sync for combos"`) or inferred from graph analysis (components with no downstream consumers, tables with no screen readers). The inference approach is more maintainable but less precise. Needs decision before Phase 4.

**OQ3: Should the Edge Function support provider switching at runtime or only at deploy time?**
Currently scoped as deploy-time env var configuration (matching `Inference::PROVIDERS` detection). Runtime switching would require a UI selector and multiple API keys configured simultaneously. Leaning toward deploy-time only for simplicity.
