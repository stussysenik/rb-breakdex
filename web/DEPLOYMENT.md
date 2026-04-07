# Deployment

## Live URLs

| URL | Description |
|-----|-------------|
| **[brain.breakdex.stussysenik.com](https://brain.breakdex.stussysenik.com)** | Custom domain (primary) |
| **[web-senik.vercel.app](https://web-senik.vercel.app)** | Vercel default URL |

## Vercel Setup

1. Import this repo to Vercel
2. Set root directory to `web/`
3. Add environment variables: `NIM_API_KEY`
4. Deploy

### Build Pipeline

The build command (`npm run build`) runs `vite build` which produces static pages for
browse/graph/query routes and Edge Functions for `/api/chat` and `/api/ideate`.

Fixture JSON files (`components.json`, `graph.json`, `system-stats.json`) are committed
to the repo so Vercel doesn't need Ruby at build time. To regenerate fixtures locally
from the Ruby DSL, run `npm run export`.

### Adapter Configuration

The project uses `@sveltejs/adapter-vercel` (not `adapter-static`) so that:
- Static pages (`/`, `/graph`, `/query`, `/ideate`, `/browse`) are prerendered at build time
- Dynamic routes (`/browse/[cluster]`, `/browse/[cluster]/[component]`) render client-side
- API routes (`/api/chat`, `/api/ideate`) deploy as Edge Functions

## Custom Domain

1. Add `brain.breakdex.stussysenik.com` in Vercel project settings > Domains
2. Add A record: `brain.breakdex` -> `76.76.21.21`
3. Vercel auto-provisions HTTPS

## GitHub Webhook

Automatic: Vercel connects to the repo and rebuilds on push to main.
Preview deployments are created for other branches.

## Rollback

1. Go to Vercel dashboard > Deployments
2. Find the previous working deployment
3. Click "..." > "Promote to Production"
4. Instant rollback, no rebuild needed

---

## Deployment Verification Checklists

### 11.5: Webhook Verification

- [ ] Push a commit to `main`
- [ ] Vercel dashboard shows a new deployment triggered
- [ ] Build log shows `=== Breakdex DSL Export ===` output
- [ ] Build completes successfully (green checkmark)
- [ ] Preview URL is accessible and renders the app

### 11.6: End-to-End Pipeline

- [ ] Ruby DSL export step runs (or falls back to fixtures)
- [ ] SvelteKit build produces static pages and Edge Functions
- [ ] Deployed site loads at production URL
- [ ] `/browse` page renders component list
- [ ] `/graph` page renders the dependency graph
- [ ] `/query` page loads the search interface
- [ ] `/api/chat` responds (with valid API key configured)
- [ ] `/api/ideate` responds (with valid API key configured)

### 11.7: Rollback Verification

- [ ] On build failure, previous deployment remains active
- [ ] Users are never served a broken build
- [ ] "Promote to Production" on a prior deployment works instantly
- [ ] Rollback does not require a rebuild

### 11.8: API Key Security

- [ ] `NIM_API_KEY` is set as a Vercel environment variable (not in code)
- [ ] `.env` and `.env.*` are in `.gitignore`
- [ ] Client-side bundle does not contain the API key (inspect network/source)
- [ ] API routes access keys via `$env/dynamic/private`, not `import.meta.env.VITE_*`
- [ ] No secrets appear in the build log output
