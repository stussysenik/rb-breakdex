## 1. Project Scaffold & SvelteKit Setup

- [x] 1.1 Create `web/` directory with SvelteKit 5 project (`npm create svelte@latest`) using `adapter-static`
- [x] 1.2 Configure `svelte.config.js` with `@sveltejs/adapter-static`, SSG prerender all routes
- [x] 1.3 Add `web/vite.config.ts` with JSON import support for `$lib/data/*.json`
- [x] 1.4 Create route structure: `/`, `/browse/[cluster]`, `/browse/[cluster]/[component]`, `/graph`, `/query`, `/ideate`
- [x] 1.5 Add shared layout (`+layout.svelte`) with mobile-first responsive shell, navigation bar, and persistent search bar slot
- [x] 1.6 Set up Tailwind CSS (or equivalent utility CSS) in `web/`
- [x] 1.7 Add `web/.gitignore` excluding `node_modules/`, `build/`, `.svelte-kit/`, `src/lib/data/*.json`

## 2. DSL Export Pipeline (Ruby Side)

- [x] 2.1 Add `breakdex graph --format json` CLI command — serializes `Graph.edges` as `[{from, to, type}]` plus `Graph.cycles` output
- [x] 2.2 Add `breakdex stats --format json` CLI command — serializes aggregate counts (components, tables, screens, tokens, animations, edges, clusters, cycles, per-cluster breakdown, per-edge-type distribution)
- [x] 2.3 Extend `breakdex contracts --format json` to include semantic metadata: answers, states, invariants, preferences, plus type-specific fields (Table columns/indexes/foreign_keys/concerns, Token values, Screen tabs/routes/view_modes/interactions, Animation durations/curves/springs)
- [x] 2.4 Add source-line reference tagging — each component gets a `source` field with `{file, line_start}` via `const_source_location`, `null` if unresolvable
- [x] 2.5 Add export validation — check all cross-references across 10 edge types, log warnings for dangling references, write `validation_warnings` count to stats
- [x] 2.6 Add incremental diff detection — compare current vs previous export, produce `diff.json` with added/removed/modified components and edges
- [x] 2.7 Ensure deterministic JSON output (sorted keys) for stable diffs across runs
- [x] 2.8 Write RSpec tests for all three new/enhanced CLI commands and validation logic

## 3. Build Bridge (Ruby → SvelteKit)

- [x] 3.1 Create `web/scripts/export-dsl.sh` — runs `bundle install`, then `breakdex contracts --format json`, `breakdex graph --format json`, `breakdex stats --format json`, validates output, copies to `web/src/lib/data/`
- [x] 3.2 Convert Ruby snake_case keys to JavaScript camelCase in the export script output
- [x] 3.3 Generate `web/src/lib/data/index.ts` barrel file with typed exports for all 7 JSON files
- [x] 3.4 Define TypeScript interfaces in `web/src/lib/types.ts` matching the JSON schema (Component, GraphEdge, Table, Token, Screen, Animation, SystemStats, Diff)
- [x] 3.5 Add `prebuild` script in `web/package.json` that invokes `export-dsl.sh`
- [x] 3.6 Create sample/fixture JSON files for local development without requiring Ruby runtime
- [x] 3.7 Verify end-to-end: `cd web && npm run build` succeeds with SvelteKit consuming exported JSON

## 4. Browse Mode — Dashboard & Cluster Explorer

- [x] 4.1 Build system overview dashboard (`/`) — 8 cluster cards with name, component count, kind breakdown, cluster type (spine/plugin/island/cross-cutting from `CLI::CLUSTER_TYPES`)
- [x] 4.2 Add system stats section — total components, tables, screens, tokens, animations, edges from `system-stats.json`
- [x] 4.3 Add identity facets summary (app name, platform, architecture description)
- [x] 4.4 Build cluster explorer view (`/browse/[cluster]`) — list components grouped by kind (Feature, Service, Plugin, Theme, System, Table, Token, Screen, Animation) with purpose and dependency count
- [x] 4.5 Style cluster cards with distinct colors per cluster, mobile-first responsive grid

## 5. Browse Mode — Component Detail Views

- [x] 5.1 Build component detail page (`/browse/[cluster]/[component]`) — purpose, semantics, all relationship lists (depends_on, reads_from, writes_to, renders_with, edited_by, configured_by, touches, breaks_if, validated_by)
- [x] 5.2 Render answers Q&A pairs, states with when/behavior, invariants with rule/enforced_by, preferences with use/over/reason
- [x] 5.3 Add type-specific sections: Table → columns/indexes/foreign_keys/concerns, Token → key-value pairs with color swatches, Screen → tab/routes/view_modes/interactions/empty_state, Animation → durations/curves/springs/respects
- [x] 5.4 Implement cross-reference navigation — every component name in relationships is a tappable link to `/browse/[cluster]/[component]`
- [x] 5.5 Add source-line reference display — show `source.file:source.line_start` with link/copy capability
- [x] 5.6 Build store inspector sub-view — all Tables grouped by concern, foreign key visualization, reader/writer component listing
- [x] 5.7 Build screen catalog sub-view — Screens grouped by tab vs modal, route listing
- [x] 5.8 Build token/animation browser sub-views

## 6. Dependency Graph Visualization

- [x] 6.1 Install `d3-force` and create `<ForceGraph>` Svelte component with SVG rendering
- [x] 6.2 Map `graph.json` edges to d3-force links, `components.json` to d3-force nodes
- [x] 6.3 Implement node visual encoding — color by cluster, shape by kind (Feature=circle, Service=diamond, Table=square, Screen=hexagon, Plugin=triangle, Theme=rounded-rect, System=octagon, Token=star, Animation=pentagon), size by connection count
- [x] 6.4 Implement edge visual encoding — solid for depends_on, dashed for reads_from, red for breaks_if, dotted for foreign_key, directed arrows
- [x] 6.5 Add drag, zoom (scroll/pinch), and pan interactions
- [x] 6.6 Add cluster filtering — toggle clusters on/off via checkbox sidebar/drawer
- [x] 6.7 Add edge type filtering — toggle individual edge types from `Graph::ALL_EDGE_TYPES`
- [x] 6.8 Implement blast radius highlighting — select a node → highlight direct (red) and transitive (orange) affected components using pre-computed blast radius data
- [x] 6.9 Add node selection detail panel — show component info, upstream/downstream lists, link to browse detail view
- [x] 6.10 Add cycle detection overlay — highlight cycles from `graph.json` cycles array with distinct visual treatment
- [x] 6.11 Add graph legend — color-to-cluster, shape-to-kind, edge-style-to-type
- [x] 6.12 Mobile responsive — simplified layout on small screens, bottom sheet for detail panel, touch gesture support

## 7. Query Mode — Smart Search

- [x] 7.1 Install Fuse.js and create search index at build time from `components.json` with weighted keys (answers 3x, semantics 2x, states 2x, purpose 1x)
- [x] 7.2 Build persistent `<SearchBar>` component — present on every page, instant results within 100ms, matches component names, purposes, semantics, table columns, screen routes
- [x] 7.3 Implement search result rendering — grouped by type (Components, Tables, Screens, Tokens), relevance scoring, matched field highlighting, click-to-navigate
- [x] 7.4 Add keyboard navigation for search results (arrow keys, Enter to select, Escape to dismiss)
- [x] 7.5 Detect low-quality results (below score threshold) and suggest switching to NIM chat

## 8. Query Mode — NIM Chat

- [x] 8.1 Create Edge Function at `web/src/routes/api/chat/+server.ts` — POST endpoint, reads `NIM_API_KEY` from env, proxies to NIM API with streaming SSE
- [x] 8.2 Implement context injection in the Edge Function — receive `contextComponents` array from client, look up in baked JSON, build context string mirroring `Inference#build_context` format, use same system prompt
- [x] 8.3 Add provider detection logic matching `Inference::PROVIDERS` priority: NIM → GLM → OpenAI → custom (based on env vars)
- [x] 8.4 Add rate limiting — 30 requests/session/hour, return 429 with retryAfter header
- [x] 8.5 Build chat panel UI — slide-up drawer on mobile, sidebar on desktop, streaming message display, user/assistant message bubbles
- [x] 8.6 Implement conversation persistence — localStorage with namespaced key, clear button, quota overflow fallback to in-memory
- [x] 8.7 Add graceful fallback — if NIM unavailable, show "chat requires connectivity" message, search continues working
- [x] 8.8 Handle errors: 503 for missing API key, 502 for upstream NIM failure, clear user-facing error messages

## 9. Ideate Mode

- [x] 9.1 Build gap detection engine (client-side) — analyze `components.json` for: components with empty semantics/purpose, Tables without readers, Screens without routes, clusters with low semantic coverage percentage
- [x] 9.2 Implement dependency-aware priority ranking — score by downstream count, blast radius amplification, cluster completeness weighting
- [x] 9.3 Create Edge Function at `web/src/routes/api/ideate/+server.ts` — receives gap list + dependency graph + system stats, sends to NIM, returns 3-5 prioritized suggestions with effort estimates (S/M/L)
- [x] 9.4 Build ideate page UI (`/ideate`) — prioritized suggestion cards with title, description, severity, effort estimate, affected cluster
- [x] 9.5 Add OpenSpec integration — read `openspec/changes/` at build time, cross-reference with detected gaps, tag suggestions as "already planned" / "partially planned" / "new opportunity"
- [x] 9.6 Implement "What If" exploration — text input "What if I added X?" → NIM reasons about cluster placement, required stores, dependencies, suggested DSL structure
- [x] 9.7 Add tap-to-explore — tap a suggestion → opens in chat panel with pre-loaded context for deeper conversation
- [x] 9.8 Implement suggestion caching — cache NIM suggestions client-side, invalidate on new deploy (compare build timestamp)

## 10. PWA & Offline Support

- [x] 10.1 Add `web/static/manifest.json` with app name, icons, theme color, display: standalone
- [x] 10.2 Implement service worker with cache-first strategy — precache all static pages, CSS, JS bundles, and JSON data files at install
- [x] 10.3 Add offline detection — show clear "offline" indicator, disable chat/ideate buttons with "requires connectivity" message
- [x] 10.4 Implement service worker update flow — detect new deployment, prompt user for refresh
- [x] 10.5 Test offline browse, graph, and search functionality after initial cache

## 11. Deployment & Infrastructure

- [x] 11.1 Create Vercel project linked to rb-breakdex repo, root directory `web/`
- [x] 11.2 Configure Vercel build command: `bash scripts/export-dsl.sh && npm run build`
- [x] 11.3 Set Vercel environment variables: `NIM_API_KEY`, optionally `GLM_API_KEY`, `OPENAI_API_KEY`
- [x] 11.4 Configure custom domain `system.stussysenik.com` — CNAME to Vercel, verify HTTPS
- [x] 11.5 Set up GitHub webhook — push to main triggers Vercel rebuild
- [x] 11.6 Verify build pipeline end-to-end: push → webhook → Ruby export → SvelteKit build → deploy → site live
- [x] 11.7 Test rollback — trigger a bad build, verify previous deployment remains active, verify one-click rollback works
- [x] 11.8 Verify NIM API key is not exposed in any client-side bundle or response

## 12. Integration Testing & Polish

- [x] 12.1 Test cross-reference navigation end-to-end — ComponentLink resolves names via getComponentUrl, links to /browse/{cluster}/{component}
- [x] 12.2 Test search → chat handoff — SearchBar detects low-quality results (score > 0.6), suggests "Ask the AI →" linking to /query?mode=chat
- [x] 12.3 Test ideate → chat handoff — ChatPanel accepts initialMessage prop, ideate page passes suggestion context
- [x] 12.4 Test graph → browse handoff — ForceGraph detail panel includes "View in Browse →" link to /browse/{cluster}/{component}
- [x] 12.5 Test mobile responsive layout — all components use mobile-first CSS, 44px touch targets, bottom nav on mobile, top nav on desktop
- [ ] 12.6 Test PWA install flow on iOS Safari and Android Chrome (requires deployed app)
- [ ] 12.7 Run Lighthouse audit — target 90+ on Performance, Accessibility, Best Practices, SEO (requires deployed app)
- [ ] 12.8 Test with stale/empty data — verify graceful handling when DSL export is empty or JSON is malformed (requires manual test)
