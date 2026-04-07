## ADDED Requirements

### Requirement: Vercel SSG deployment
The web application SHALL be deployed on Vercel using SvelteKit 5 static site generation (SSG). All browse and search pages MUST be pre-rendered as static HTML at build time. The `/api/chat` and `/api/ideate` endpoints SHALL be deployed as Vercel Edge Functions that proxy requests to the NIM API.

#### Scenario: Static pages are pre-rendered at build time
- **WHEN** the Vercel build completes successfully
- **THEN** all browse and search routes are output as static HTML files
- **AND** no server-side rendering occurs at request time for browse/search pages

#### Scenario: Edge Functions serve API endpoints
- **WHEN** a client sends a POST request to `/api/chat` or `/api/ideate`
- **THEN** the request is handled by a Vercel Edge Function
- **AND** the Edge Function proxies the request to the NIM API with the server-side API key
- **AND** the response is streamed back to the client

### Requirement: GitHub webhook rebuild
A push to the `main` branch of the `rb-breakdex` repository SHALL trigger a Vercel rebuild. The DSL export step MUST run as part of the build pipeline so that the deployed site always reflects the latest DSL state.

#### Scenario: Push to main triggers rebuild
- **WHEN** a commit is pushed to the `main` branch of the `rb-breakdex` repository
- **THEN** Vercel receives a webhook notification
- **AND** a new deployment build is triggered automatically

#### Scenario: Non-main branch push does not trigger production rebuild
- **WHEN** a commit is pushed to a branch other than `main`
- **THEN** a production deployment MUST NOT be triggered
- **AND** a preview deployment MAY be created for the branch

### Requirement: Custom domain with HTTPS
The web application SHALL be accessible at `system.stussysenik.com`. The domain MUST be configured as a CNAME pointing to Vercel. HTTPS SHALL be provisioned and enforced automatically by Vercel.

#### Scenario: Domain resolves to Vercel deployment
- **WHEN** a user navigates to `https://system.stussysenik.com`
- **THEN** the request resolves via CNAME to the Vercel deployment
- **AND** the response serves the latest successful build of the web application

#### Scenario: HTTPS is enforced
- **WHEN** a user navigates to `http://system.stussysenik.com` (plain HTTP)
- **THEN** the request MUST be redirected to `https://system.stussysenik.com`
- **AND** the TLS certificate SHALL be valid and automatically renewed by Vercel

### Requirement: NIM API key security
The `NIM_API_KEY` SHALL be stored as a Vercel environment variable and MUST only be accessible server-side via Edge Functions. The API key MUST NOT be bundled into client-side JavaScript, embedded in static HTML, or exposed in any browser-accessible response.

#### Scenario: API key is available to Edge Functions
- **WHEN** an Edge Function at `/api/chat` or `/api/ideate` executes
- **THEN** the function can read `NIM_API_KEY` from `process.env`
- **AND** the key is used to authenticate requests to the NIM API

#### Scenario: API key is not exposed to the client
- **WHEN** the SvelteKit build produces client-side JavaScript bundles
- **THEN** no bundle, source map, or static asset SHALL contain the `NIM_API_KEY` value
- **AND** the key MUST NOT appear in any HTML response served to the browser

#### Scenario: Direct API key request is denied
- **WHEN** a client attempts to access the `NIM_API_KEY` by inspecting network responses, JavaScript bundles, or environment variable endpoints
- **THEN** the key MUST NOT be discoverable through any client-accessible vector

### Requirement: PWA offline support
The web application SHALL function as a Progressive Web App (PWA). A service worker MUST cache all static pages and JSON data files so that browse and search functionality works without network connectivity. Features requiring the NIM API (chat and ideate) SHALL display a clear "requires connectivity" message when offline.

#### Scenario: Browse works offline after initial visit
- **WHEN** a user has previously visited the web application while online
- **AND** the service worker has cached static pages and JSON data
- **AND** the user subsequently loses network connectivity
- **THEN** browse and search pages MUST load from the service worker cache
- **AND** navigation between cached pages MUST function normally

#### Scenario: Chat shows connectivity required message when offline
- **WHEN** a user navigates to the chat or ideate interface while offline
- **THEN** the application SHALL display a message indicating that chat and ideate features require an active internet connection
- **AND** the message MUST be user-friendly and clearly explain why the feature is unavailable

#### Scenario: Service worker updates cached content
- **WHEN** a new deployment is published to Vercel
- **AND** a user with a previously cached version visits the site while online
- **THEN** the service worker SHALL fetch and cache the updated static pages and JSON data
- **AND** the user SHALL receive the updated content on the next navigation or page refresh

### Requirement: Build pipeline
The Vercel build command SHALL execute a two-stage pipeline: (1) Ruby DSL export generating JSON files from the breakdex gem, followed by (2) SvelteKit build consuming those JSON files to produce static HTML. The DSL export MUST complete successfully before the SvelteKit build begins. Both stages MUST succeed for the deployment to proceed.

#### Scenario: Build pipeline executes in correct order
- **WHEN** a Vercel build is triggered
- **THEN** the build command SHALL first run the Ruby DSL export step (e.g., `bundle exec breakdex contracts --format json`)
- **AND** the exported JSON files SHALL be written to the path consumed by SvelteKit (e.g., `web/src/lib/data/`)
- **AND** only after the DSL export succeeds SHALL the SvelteKit build step execute

#### Scenario: DSL export failure aborts the build
- **WHEN** the Ruby DSL export step fails (non-zero exit code)
- **THEN** the SvelteKit build step MUST NOT execute
- **AND** the Vercel deployment MUST fail with a clear error indicating the DSL export failed

#### Scenario: SvelteKit build consumes exported JSON
- **WHEN** the SvelteKit build step executes
- **THEN** it SHALL read the JSON files produced by the DSL export step
- **AND** use them to generate statically rendered browse and search pages

### Requirement: Rollback strategy
Vercel's instant rollback capability SHALL be available for all deployments. If a build fails or post-deployment issues are detected, the previous successful deployment MUST be restorable without triggering a new build.

#### Scenario: Rollback to previous deployment after failed build
- **WHEN** a Vercel build fails (DSL export error, SvelteKit build error, or runtime check failure)
- **THEN** the previous successful deployment SHALL remain active and serving traffic
- **AND** no downtime SHALL occur due to the failed build

#### Scenario: Manual rollback after detecting issues
- **WHEN** a deployment succeeds but post-deployment issues are detected (e.g., broken pages, incorrect data)
- **THEN** an operator SHALL be able to trigger an instant rollback to the previous deployment via the Vercel dashboard or CLI
- **AND** the rollback MUST take effect without running a new build
- **AND** the rolled-back deployment SHALL serve the exact content of the previous successful build
