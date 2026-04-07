<script lang="ts">
	/**
	 * Ideate Page (Tasks 9.4, 9.5, 9.7, 9.8)
	 *
	 * On mount: runs client-side gap detection → shows local gap analysis immediately.
	 * Optionally fetches NIM suggestions via "Get AI Suggestions" button.
	 * Integrates OpenSpec change tagging, tap-to-explore chat, and suggestion caching.
	 */

	import { onMount } from 'svelte';
	import {
		analyzeGaps,
		summarizeGaps,
		type Gap,
		type GapSummary,
		type Suggestion,
		type CachedSuggestions
	} from '$lib/gaps';
	import { stats, graph } from '$lib/data';
	import openspecChanges from '$lib/data/openspec-changes.json';
	import WhatIfPanel from '$lib/components/WhatIfPanel.svelte';
	import ChatPanel from '$lib/components/ChatPanel.svelte';

	// ── State ───────────────────────────────────────────────────────────────

	let gaps = $state<Gap[]>([]);
	let summary = $state<GapSummary>({ total: 0, critical: 0, important: 0, niceToHave: 0 });
	let suggestions = $state<Suggestion[]>([]);
	let loadingSuggestions = $state(false);
	let suggestionsError = $state('');
	let lastUpdated = $state<string | null>(null);

	// Chat panel state (task 9.7)
	let chatOpen = $state(false);
	let chatInitialMessage = $state('');

	// Build timestamp for cache invalidation (task 9.8)
	const BUILD_TIMESTAMP = '__BUILD_TS__';
	const CACHE_KEY = 'breakdex-brain-ideate';

	// ── OpenSpec Change Names (task 9.5) ────────────────────────────────────

	/** Normalized change names for fuzzy matching */
	const normalizedChangeNames: string[] = (openspecChanges as string[]).map((name: string) =>
		name.toLowerCase().replace(/[-_]/g, ' ')
	);

	/**
	 * Check if a gap title loosely matches a known OpenSpec change.
	 * Returns 'planned' | 'new' for badge rendering.
	 */
	function getOpenSpecStatus(gap: Gap): 'planned' | 'new' {
		const normalizedTitle = gap.title.toLowerCase().replace(/[-_]/g, ' ');
		const normalizedDesc = gap.description.toLowerCase().replace(/[-_]/g, ' ');

		for (const changeName of normalizedChangeNames) {
			// Check if any significant words from the change name appear in the gap
			const words = changeName.split(' ').filter((w: string) => w.length > 3);
			const matchCount = words.filter(
				(w: string) => normalizedTitle.includes(w) || normalizedDesc.includes(w)
			).length;
			if (matchCount >= 2 || (words.length === 1 && matchCount === 1)) {
				return 'planned';
			}
		}
		return 'new';
	}

	// ── Lifecycle ───────────────────────────────────────────────────────────

	onMount(() => {
		// Run gap detection immediately (client-side)
		gaps = analyzeGaps();
		summary = summarizeGaps(gaps);

		// Try to load cached suggestions (task 9.8)
		loadCachedSuggestions();
	});

	// ── Suggestion Caching (task 9.8) ───────────────────────────────────────

	function loadCachedSuggestions() {
		try {
			const raw = localStorage.getItem(CACHE_KEY);
			if (!raw) return;

			const cached: CachedSuggestions = JSON.parse(raw);
			// Validate cache: buildTimestamp must match
			if (cached.buildTimestamp === BUILD_TIMESTAMP) {
				suggestions = cached.suggestions;
				lastUpdated = cached.fetchedAt;
			} else {
				// Stale cache — clear it
				localStorage.removeItem(CACHE_KEY);
			}
		} catch {
			// Corrupt cache — ignore
		}
	}

	function cacheSuggestions(newSuggestions: Suggestion[]) {
		const cached: CachedSuggestions = {
			suggestions: newSuggestions,
			buildTimestamp: BUILD_TIMESTAMP,
			fetchedAt: new Date().toISOString()
		};
		try {
			localStorage.setItem(CACHE_KEY, JSON.stringify(cached));
			lastUpdated = cached.fetchedAt;
		} catch {
			// Quota exceeded — continue without cache
		}
	}

	// ── Fetch AI Suggestions (task 9.3 integration) ─────────────────────────

	async function fetchSuggestions() {
		if (loadingSuggestions) return;

		loadingSuggestions = true;
		suggestionsError = '';

		try {
			const res = await fetch('/api/ideate', {
				method: 'POST',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify({
					gaps: gaps.slice(0, 15),
					graphSummary: stats.edgeTypes,
					stats: {
						totalComponents: stats.totalComponents,
						totalTables: stats.totalTables,
						totalScreens: stats.totalScreens,
						totalClusters: stats.totalClusters,
						totalEdges: stats.totalEdges,
						cycles: stats.cycles
					}
				})
			});

			if (!res.ok) {
				const errData = await res.json().catch(() => ({ message: 'Unknown error' }));
				suggestionsError =
					errData.message ?? `AI provider error (${res.status}). Try again later.`;
				return;
			}

			const data = await res.json();
			suggestions = data.suggestions ?? [];
			cacheSuggestions(suggestions);
		} catch {
			suggestionsError = 'Failed to reach AI provider. Check connectivity.';
		} finally {
			loadingSuggestions = false;
		}
	}

	// ── Tap-to-Explore (task 9.7) ──────────────────────────────────────────

	function exploreGap(gap: Gap) {
		chatInitialMessage = `Tell me more about: ${gap.title}. ${gap.description}`;
		chatOpen = true;
	}

	function exploreSuggestion(suggestion: Suggestion) {
		chatInitialMessage = `Tell me more about: ${suggestion.title}. ${suggestion.description}`;
		chatOpen = true;
	}

	function closeChat() {
		chatOpen = false;
	}

	// ── Severity Badge Helpers ──────────────────────────────────────────────

	function severityClass(severity: string): string {
		switch (severity) {
			case 'critical':
				return 'badge-critical';
			case 'important':
				return 'badge-important';
			default:
				return 'badge-nice';
		}
	}

	function severityLabel(severity: string): string {
		switch (severity) {
			case 'critical':
				return 'Critical';
			case 'important':
				return 'Important';
			default:
				return 'Nice to Have';
		}
	}

	function formatTimestamp(iso: string): string {
		try {
			return new Date(iso).toLocaleString();
		} catch {
			return iso;
		}
	}
</script>

<svelte:head>
	<title>Ideate - Breakdex</title>
</svelte:head>

<div class="ideate-page">
	<!-- ── Header ── -->
	<div class="ideate-header">
		<h1 class="ideate-title">Ideate</h1>
		<p class="ideate-subtitle">Architecture gap analysis and build suggestions.</p>
	</div>

	<!-- ── Summary Stats ── -->
	<div class="stats-row">
		<div class="stat-card">
			<span class="stat-value">{summary.total}</span>
			<span class="stat-label">Gaps Found</span>
		</div>
		<div class="stat-card stat-critical">
			<span class="stat-value">{summary.critical}</span>
			<span class="stat-label">Critical</span>
		</div>
		<div class="stat-card stat-important">
			<span class="stat-value">{summary.important}</span>
			<span class="stat-label">Important</span>
		</div>
		<div class="stat-card stat-nice">
			<span class="stat-value">{summary.niceToHave}</span>
			<span class="stat-label">Nice to Have</span>
		</div>
	</div>

	<!-- ── AI Suggestions Section ── -->
	<section class="suggestions-section">
		<div class="suggestions-header">
			<h2 class="section-title">AI Suggestions</h2>
			<button
				class="ai-button"
				onclick={fetchSuggestions}
				disabled={loadingSuggestions}
			>
				{#if loadingSuggestions}
					<span class="spinner"></span>
					Analyzing...
				{:else}
					Get AI Suggestions
				{/if}
			</button>
		</div>

		{#if suggestionsError}
			<div class="error-banner" role="alert">
				{suggestionsError}
			</div>
		{/if}

		{#if suggestions.length > 0}
			<div class="suggestions-grid">
				{#each suggestions as suggestion, i}
					<div class="suggestion-card">
						<div class="suggestion-top-row">
							<span class="suggestion-rank">#{i + 1}</span>
							<span class="effort-badge effort-{suggestion.effort.toLowerCase()}">
								{suggestion.effort}
							</span>
						</div>
						<h3 class="suggestion-title">{suggestion.title}</h3>
						<p class="suggestion-description">{suggestion.description}</p>
						<div class="suggestion-meta">
							<span class="suggestion-cluster">{suggestion.cluster}</span>
						</div>
						<p class="suggestion-rationale">{suggestion.rationale}</p>
						<button
							class="explore-button"
							onclick={() => exploreSuggestion(suggestion)}
						>
							Explore in Chat &rarr;
						</button>
					</div>
				{/each}
			</div>
			{#if lastUpdated}
				<p class="last-updated">Last updated: {formatTimestamp(lastUpdated)}</p>
			{/if}
		{:else if !loadingSuggestions && !suggestionsError}
			<p class="empty-state">
				Press "Get AI Suggestions" to analyze gaps with AI and get build recommendations.
			</p>
		{/if}
	</section>

	<!-- ── Gap Cards ── -->
	<section class="gaps-section">
		<h2 class="section-title">Detected Gaps</h2>

		{#if gaps.length === 0}
			<p class="empty-state">No gaps detected. The architecture looks well-covered.</p>
		{:else}
			<div class="gaps-grid">
				{#each gaps as gap}
					{@const openspecStatus = getOpenSpecStatus(gap)}
					<div class="gap-card">
						<div class="gap-top-row">
							<span class="severity-badge {severityClass(gap.severity)}">
								{severityLabel(gap.severity)}
							</span>
							{#if openspecStatus === 'planned'}
								<span class="openspec-badge openspec-planned">Already Planned</span>
							{:else}
								<span class="openspec-badge openspec-new">New Opportunity</span>
							{/if}
							<span class="gap-score" title="Priority score">
								{gap.score}
							</span>
						</div>
						<h3 class="gap-title">{gap.title}</h3>
						<p class="gap-description">{gap.description}</p>
						{#if gap.cluster}
							<div class="gap-meta">
								<span class="gap-cluster">{gap.cluster}</span>
							</div>
						{/if}
						{#if gap.affectedComponents.length > 0}
							<details class="gap-components">
								<summary class="gap-components-summary">
									{gap.affectedComponents.length} affected component{gap.affectedComponents.length !== 1 ? 's' : ''}
								</summary>
								<ul class="gap-components-list">
									{#each gap.affectedComponents as comp}
										<li>{comp}</li>
									{/each}
								</ul>
							</details>
						{/if}
						<button
							class="explore-button"
							onclick={() => exploreGap(gap)}
						>
							Explore in Chat &rarr;
						</button>
					</div>
				{/each}
			</div>
		{/if}
	</section>

	<!-- ── What If Panel (task 9.6) ── -->
	<section class="what-if-section">
		<WhatIfPanel />
	</section>
</div>

<!-- ── Chat Panel (task 9.7) ── -->
<ChatPanel open={chatOpen} onclose={closeChat} initialMessage={chatInitialMessage} />

<style>
	/* ===== Page Layout ===== */
	.ideate-page {
		padding: 1rem;
		padding-bottom: 5rem;
		max-width: 80rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.ideate-page {
			padding: 1.5rem;
			padding-bottom: 2rem;
		}
	}

	@media (min-width: 1024px) {
		.ideate-page {
			padding: 2rem;
		}
	}

	/* ===== Header ===== */
	.ideate-header {
		margin-bottom: 1.5rem;
	}

	.ideate-title {
		font-size: 1.5rem;
		font-weight: 700;
		color: var(--color-text-primary);
	}

	@media (min-width: 640px) {
		.ideate-title {
			font-size: 1.875rem;
		}
	}

	.ideate-subtitle {
		margin-top: 0.25rem;
		font-size: 0.875rem;
		color: var(--color-text-secondary);
	}

	/* ===== Stats Row ===== */
	.stats-row {
		display: grid;
		grid-template-columns: repeat(2, 1fr);
		gap: 0.75rem;
		margin-bottom: 1.5rem;
	}

	@media (min-width: 640px) {
		.stats-row {
			grid-template-columns: repeat(4, 1fr);
		}
	}

	.stat-card {
		display: flex;
		flex-direction: column;
		align-items: center;
		padding: 0.875rem 0.5rem;
		background-color: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
	}

	.stat-value {
		font-size: 1.5rem;
		font-weight: 700;
		color: var(--color-text-primary);
		line-height: 1;
	}

	.stat-label {
		font-size: 0.75rem;
		color: var(--color-text-muted);
		margin-top: 0.25rem;
	}

	.stat-critical .stat-value {
		color: var(--color-error);
	}

	.stat-important .stat-value {
		color: var(--color-warning);
	}

	.stat-nice .stat-value {
		color: var(--color-success);
	}

	/* ===== Section Titles ===== */
	.section-title {
		font-size: 1.125rem;
		font-weight: 600;
		color: var(--color-text-primary);
		margin: 0;
	}

	/* ===== AI Suggestions Section ===== */
	.suggestions-section {
		margin-bottom: 2rem;
	}

	.suggestions-header {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 0.75rem;
		margin-bottom: 1rem;
		flex-wrap: wrap;
	}

	.ai-button {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		padding: 0 1rem;
		min-height: var(--touch-min);
		background-color: var(--color-accent);
		color: white;
		border: none;
		border-radius: 0.5rem;
		font-size: 0.875rem;
		font-weight: 500;
		cursor: pointer;
		transition: background-color 0.15s ease;
		white-space: nowrap;
	}

	.ai-button:hover:not(:disabled) {
		background-color: var(--color-accent-hover);
	}

	.ai-button:disabled {
		opacity: 0.6;
		cursor: not-allowed;
	}

	.spinner {
		display: inline-block;
		width: 0.875rem;
		height: 0.875rem;
		border: 2px solid rgba(255, 255, 255, 0.3);
		border-top-color: white;
		border-radius: 50%;
		animation: spin 0.6s linear infinite;
	}

	@keyframes spin {
		to {
			transform: rotate(360deg);
		}
	}

	.error-banner {
		padding: 0.625rem 0.75rem;
		background-color: color-mix(in srgb, var(--color-error) 12%, transparent);
		border: 1px solid color-mix(in srgb, var(--color-error) 25%, transparent);
		border-radius: 0.5rem;
		color: var(--color-error);
		font-size: 0.8125rem;
		margin-bottom: 1rem;
	}

	.suggestions-grid {
		display: grid;
		grid-template-columns: 1fr;
		gap: 0.75rem;
	}

	@media (min-width: 768px) {
		.suggestions-grid {
			grid-template-columns: repeat(2, 1fr);
		}
	}

	.suggestion-card {
		background-color: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
		padding: 1rem;
		display: flex;
		flex-direction: column;
		gap: 0.5rem;
		transition: border-color 0.15s ease;
	}

	.suggestion-card:hover {
		border-color: var(--color-border-hover);
	}

	.suggestion-top-row {
		display: flex;
		align-items: center;
		gap: 0.5rem;
	}

	.suggestion-rank {
		font-size: 0.75rem;
		font-weight: 700;
		color: var(--color-accent);
	}

	.effort-badge {
		display: inline-flex;
		align-items: center;
		justify-content: center;
		padding: 0.125rem 0.5rem;
		border-radius: 9999px;
		font-size: 0.6875rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.05em;
	}

	.effort-s {
		background-color: color-mix(in srgb, var(--color-success) 15%, transparent);
		color: var(--color-success);
	}

	.effort-m {
		background-color: color-mix(in srgb, var(--color-warning) 15%, transparent);
		color: var(--color-warning);
	}

	.effort-l {
		background-color: color-mix(in srgb, var(--color-error) 15%, transparent);
		color: var(--color-error);
	}

	.suggestion-title {
		font-size: 0.9375rem;
		font-weight: 600;
		color: var(--color-text-primary);
		margin: 0;
		line-height: 1.3;
	}

	.suggestion-description {
		font-size: 0.8125rem;
		color: var(--color-text-secondary);
		margin: 0;
		line-height: 1.5;
	}

	.suggestion-meta {
		display: flex;
		gap: 0.5rem;
		flex-wrap: wrap;
	}

	.suggestion-cluster {
		display: inline-flex;
		padding: 0.125rem 0.5rem;
		background-color: var(--color-surface-tertiary);
		border-radius: 0.25rem;
		font-size: 0.6875rem;
		color: var(--color-text-muted);
	}

	.suggestion-rationale {
		font-size: 0.75rem;
		color: var(--color-text-muted);
		margin: 0;
		line-height: 1.5;
		font-style: italic;
	}

	.last-updated {
		margin-top: 0.75rem;
		font-size: 0.75rem;
		color: var(--color-text-muted);
	}

	.empty-state {
		padding: 1.5rem 1rem;
		text-align: center;
		font-size: 0.875rem;
		color: var(--color-text-muted);
		background-color: var(--color-surface-secondary);
		border: 1px dashed var(--color-border-default);
		border-radius: 0.75rem;
	}

	/* ===== Gap Cards ===== */
	.gaps-section {
		margin-bottom: 2rem;
	}

	.gaps-section .section-title {
		margin-bottom: 1rem;
	}

	.gaps-grid {
		display: grid;
		grid-template-columns: 1fr;
		gap: 0.75rem;
	}

	@media (min-width: 768px) {
		.gaps-grid {
			grid-template-columns: repeat(2, 1fr);
		}
	}

	.gap-card {
		background-color: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
		padding: 1rem;
		display: flex;
		flex-direction: column;
		gap: 0.5rem;
		transition: border-color 0.15s ease;
	}

	.gap-card:hover {
		border-color: var(--color-border-hover);
	}

	.gap-top-row {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		flex-wrap: wrap;
	}

	/* ===== Severity Badges ===== */
	.severity-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.125rem 0.5rem;
		border-radius: 9999px;
		font-size: 0.6875rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.05em;
	}

	.badge-critical {
		background-color: color-mix(in srgb, var(--color-error) 15%, transparent);
		color: var(--color-error);
	}

	.badge-important {
		background-color: color-mix(in srgb, var(--color-warning) 15%, transparent);
		color: var(--color-warning);
	}

	.badge-nice {
		background-color: color-mix(in srgb, var(--color-success) 15%, transparent);
		color: var(--color-success);
	}

	/* ===== OpenSpec Badges (task 9.5) ===== */
	.openspec-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.125rem 0.5rem;
		border-radius: 9999px;
		font-size: 0.6875rem;
		font-weight: 500;
	}

	.openspec-planned {
		background-color: color-mix(in srgb, var(--color-success) 12%, transparent);
		color: var(--color-success);
	}

	.openspec-new {
		background-color: color-mix(in srgb, var(--color-info) 12%, transparent);
		color: var(--color-info);
	}

	.gap-score {
		margin-left: auto;
		font-size: 0.6875rem;
		font-weight: 600;
		color: var(--color-text-muted);
		background-color: var(--color-surface-tertiary);
		padding: 0.125rem 0.375rem;
		border-radius: 0.25rem;
	}

	.gap-title {
		font-size: 0.9375rem;
		font-weight: 600;
		color: var(--color-text-primary);
		margin: 0;
		line-height: 1.3;
	}

	.gap-description {
		font-size: 0.8125rem;
		color: var(--color-text-secondary);
		margin: 0;
		line-height: 1.5;
	}

	.gap-meta {
		display: flex;
		gap: 0.5rem;
	}

	.gap-cluster {
		display: inline-flex;
		padding: 0.125rem 0.5rem;
		background-color: var(--color-surface-tertiary);
		border-radius: 0.25rem;
		font-size: 0.6875rem;
		color: var(--color-text-muted);
	}

	/* ===== Affected Components Expandable ===== */
	.gap-components {
		font-size: 0.8125rem;
	}

	.gap-components-summary {
		cursor: pointer;
		color: var(--color-accent);
		font-size: 0.75rem;
		font-weight: 500;
		padding: 0.25rem 0;
		min-height: auto;
		min-width: auto;
	}

	.gap-components-summary:hover {
		color: var(--color-accent-hover);
	}

	.gap-components-list {
		margin: 0.375rem 0 0;
		padding-left: 1rem;
		font-size: 0.75rem;
		color: var(--color-text-muted);
		line-height: 1.6;
		list-style: disc;
	}

	.gap-components-list li {
		word-break: break-all;
	}

	/* ===== Explore Button ===== */
	.explore-button {
		display: flex;
		align-items: center;
		justify-content: center;
		margin-top: 0.25rem;
		padding: 0 0.75rem;
		min-height: var(--touch-min);
		background-color: transparent;
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		color: var(--color-accent);
		font-size: 0.8125rem;
		font-weight: 500;
		cursor: pointer;
		transition: background-color 0.15s ease, border-color 0.15s ease;
		align-self: flex-start;
	}

	.explore-button:hover {
		background-color: color-mix(in srgb, var(--color-accent) 8%, transparent);
		border-color: var(--color-accent);
	}

	/* ===== What If Section ===== */
	.what-if-section {
		margin-bottom: 2rem;
	}
</style>
