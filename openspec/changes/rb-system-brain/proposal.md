## Why

The breakdex gem already models the full architecture as a queryable Ruby DSL — 8 clusters, 16+ components, dependency graph, semantic search, and LLM inference via NIM/GLM. But accessing this knowledge requires a terminal and `bundle exec breakdex`. A web-based system brain would make the DSL browseable, searchable, and explorable from any device — and add an ideation layer that surfaces gaps and suggests what to build next based on dependency analysis.

## What Changes

- **New SvelteKit 5 web application** at `web/` consuming the DSL's structured JSON contract output
- **Build-time DSL export pipeline**: `bundle exec breakdex contracts --format json` generates the static data layer at deploy time — no database, the DSL IS the database
- **Browse mode**: Navigate clusters, components, stores, screens, tokens, and animations with linked cross-references and source-line tracing
- **Interactive dependency graph**: Force-directed visualization of the `Graph` engine's edges (depends_on, reads_from, writes_to, breaks_if, foreign_key) with blast radius highlighting
- **Query mode**: Smart search bar hitting pre-parsed JSON for simple lookups + NIM-powered chat panel for complex questions (reusing the `Inference` engine's system prompt and context-building approach)
- **Ideate mode**: Gap-driven suggestions engine — reads open gaps, cross-references the dependency graph, and uses NIM to generate prioritized "what should I build next?" recommendations
- **Vercel deployment** with Edge Functions proxying NIM API, GitHub webhook triggering rebuild on push

## Capabilities

### New Capabilities
- `dsl-export`: Build-time JSON export pipeline that transforms `Registry.export_contracts`, `Graph.edges`, and semantic metadata into a web-consumable static data layer with source-line references
- `browse-mode`: Mobile-first navigation UI — system overview dashboard, cluster explorer, component detail views, store inspector, screen catalog, token/animation browsers with linked cross-references
- `dependency-graph`: Interactive force-directed graph visualization of `Graph` edges with filtering by cluster, edge type, and blast radius highlighting on node selection
- `query-mode`: Dual-interface search — smart search bar against pre-parsed JSON index + NIM-powered conversational chat panel with DSL context injection via Edge Function proxy
- `ideate-mode`: Gap-driven ideation engine — reads gap data, cross-references dependency graph completeness, uses NIM to generate prioritized implementation suggestions with effort estimates and "what if" exploration
- `deployment`: Vercel SSG + Edge Functions, GitHub webhook rebuild trigger, PWA offline browse with cached JSON, NIM API key management via env vars

### Modified Capabilities
_(none — this is a new web application, no existing specs are modified)_

## Impact

- **New directory**: `web/` — SvelteKit 5 project, separate from the Ruby gem
- **New build step**: DSL export script that runs `breakdex contracts --format json` and pipes graph/semantic data into `web/src/lib/data/`
- **New Vercel project**: Deployed at `system.stussysenik.com`
- **NIM API dependency**: Chat and ideation features require NIM_API_KEY (already in `.env`), proxied through Vercel Edge Functions — no key exposure to client
- **No changes to the Ruby gem itself** — the web app is a pure consumer of existing DSL output
- **GitHub webhook**: Push to main triggers Vercel rebuild → fresh DSL export → updated app
