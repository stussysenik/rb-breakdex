/// <reference types="@sveltejs/kit" />
/// <reference no-default-lib="true"/>
/// <reference lib="esnext" />
/// <reference lib="webworker" />

/**
 * Breakdex PWA Service Worker
 *
 * Strategy:
 *   - On install: pre-cache ALL build assets + static files (JSON data, icons, etc.)
 *   - On activate: purge old caches from previous versions
 *   - On fetch: cache-first for assets, network-first skip for API calls
 *
 * This ensures a breakdancer can open the app on their phone while commuting
 * and browse the full architecture offline — pages, graph JSON, search index,
 * and all static assets are served from cache.
 *
 * Verification checklist (10.5):
 *   [ ] Browse pages load from cache when offline
 *   [ ] Graph renders from cached JSON data files
 *   [ ] Search works offline (Fuse.js runs client-side against cached data)
 *   [ ] Chat shows offline message (API calls are not cached)
 *   [ ] Ideate gap analysis works client-side; NIM suggestions show offline message
 *   [ ] New version deploy triggers UpdatePrompt toast via SKIP_WAITING message
 */

import { build, files, version } from '$service-worker';

declare const self: ServiceWorkerGlobalScope;

const CACHE = `cache-${version}`;

// All build assets (JS/CSS bundles) + static files (JSON data, icons, manifest)
const ASSETS = [...build, ...files];

// ── Install: pre-cache everything ──────────────────────────────────────────
self.addEventListener('install', (event) => {
	event.waitUntil(
		caches.open(CACHE).then((cache) => cache.addAll(ASSETS))
	);
});

// ── Activate: purge old caches ─────────────────────────────────────────────
self.addEventListener('activate', (event) => {
	event.waitUntil(
		caches.keys().then((keys) =>
			Promise.all(
				keys.filter((key) => key !== CACHE).map((key) => caches.delete(key))
			)
		)
	);
});

// ── Fetch: cache-first for app shell & data, skip for API ──────────────────
self.addEventListener('fetch', (event) => {
	// Only handle GET requests
	if (event.request.method !== 'GET') return;

	const url = new URL(event.request.url);

	// Don't cache API calls — chat and ideate endpoints need real network
	if (url.pathname.startsWith('/api/')) return;

	event.respondWith(
		caches.match(event.request).then((cached) => {
			if (cached) return cached;

			return fetch(event.request).then((response) => {
				// Only cache successful responses from our origin
				if (response.ok && url.origin === self.location.origin) {
					const clone = response.clone();
					caches.open(CACHE).then((cache) => cache.put(event.request, clone));
				}
				return response;
			});
		})
	);
});

// ── Skip waiting: triggered by UpdatePrompt component ──────────────────────
self.addEventListener('message', (event) => {
	if (event.data?.type === 'SKIP_WAITING') {
		self.skipWaiting();
	}
});
