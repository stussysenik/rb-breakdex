<!--
  Query — search and AI chat interface for exploring the knowledge base.

  Two modes toggled by segmented control:
  - Search: full-page search with expanded results
  - Chat: AI-powered architecture assistant

  Mobile-first layout with 44px touch targets and dark zinc theme.
-->
<script lang="ts">
	import { browser } from '$app/environment';
	import { goto } from '$app/navigation';
	import { search, type SearchResult } from '$lib/search';
	import SearchResults from '$lib/components/SearchResults.svelte';
	import ChatPanel from '$lib/components/ChatPanel.svelte';

	type QueryMode = 'search' | 'chat';

	/** Default to search; read URL param on client mount via $effect */
	let mode = $state<QueryMode>('search');
	let chatOpen = $state(false);

	/** Read ?mode=chat from URL on client side only (safe for prerendering) */
	$effect(() => {
		if (browser) {
			const params = new URLSearchParams(window.location.search);
			if (params.get('mode') === 'chat') {
				mode = 'chat';
				chatOpen = true;
			}
		}
	});
	let query = $state('');
	let results = $state<SearchResult[]>([]);
	let selectedIndex = $state(-1);
	let inputEl = $state<HTMLInputElement | null>(null);
	let debounceTimer = $state<ReturnType<typeof setTimeout> | undefined>(undefined);

	/** Debounced search */
	$effect(() => {
		const q = query;
		clearTimeout(debounceTimer);
		if (!q.trim()) {
			results = [];
			selectedIndex = -1;
			return;
		}
		debounceTimer = setTimeout(() => {
			results = search(q);
			selectedIndex = -1;
		}, 100);

		return () => clearTimeout(debounceTimer);
	});

	/** Open chat panel when mode switches to chat */
	$effect(() => {
		if (mode === 'chat') {
			chatOpen = true;
		}
	});

	let bestScore = $derived(
		results.length > 0 && results[0].score != null ? results[0].score : 1
	);
	let lowQuality = $derived(results.length > 0 && bestScore > 0.6);

	function setMode(m: QueryMode) {
		mode = m;
		// Update URL without navigation
		const url = new URL(window.location.href);
		if (m === 'chat') {
			url.searchParams.set('mode', 'chat');
		} else {
			url.searchParams.delete('mode');
		}
		goto(url.pathname + url.search, { replaceState: true, noScroll: true });
	}

	function navigateToResult(result: SearchResult) {
		const comp = result.item.component;
		const cluster = encodeURIComponent(comp.cluster ?? 'Uncategorized');
		const name = encodeURIComponent(comp.name);
		goto(`/browse/${cluster}/${name}`);
	}

	function openChat() {
		setMode('chat');
	}

	function closeChat() {
		chatOpen = false;
		if (mode === 'chat') {
			setMode('search');
		}
	}

	function handleKeydown(e: KeyboardEvent) {
		if (e.key === 'Escape') {
			inputEl?.blur();
			return;
		}
		if (!results.length) return;

		if (e.key === 'ArrowDown') {
			e.preventDefault();
			selectedIndex = Math.min(selectedIndex + 1, results.length - 1);
		} else if (e.key === 'ArrowUp') {
			e.preventDefault();
			selectedIndex = Math.max(selectedIndex - 1, -1);
		} else if (e.key === 'Enter' && selectedIndex >= 0) {
			e.preventDefault();
			navigateToResult(results[selectedIndex]);
		}
	}

	function clearQuery() {
		query = '';
		results = [];
		selectedIndex = -1;
		inputEl?.focus();
	}
</script>

<svelte:head>
	<title>Query - Breakdex</title>
</svelte:head>

<div class="query-page">
	<!-- Header -->
	<div class="query-header">
		<h1 class="query-title">Query</h1>
		<p class="query-subtitle">Search and chat with the knowledge base.</p>

		<!-- Mode toggle -->
		<div class="mode-toggle" role="tablist" aria-label="Query mode">
			<button
				class="mode-btn"
				class:active={mode === 'search'}
				role="tab"
				aria-selected={mode === 'search'}
				onclick={() => setMode('search')}
			>
				<svg class="mode-icon" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
					<path
						fill-rule="evenodd"
						d="M9 3.5a5.5 5.5 0 100 11 5.5 5.5 0 000-11zM2 9a7 7 0 1112.452 4.391l3.328 3.329a.75.75 0 11-1.06 1.06l-3.329-3.328A7 7 0 012 9z"
						clip-rule="evenodd"
					/>
				</svg>
				Search
			</button>
			<button
				class="mode-btn"
				class:active={mode === 'chat'}
				role="tab"
				aria-selected={mode === 'chat'}
				onclick={() => setMode('chat')}
			>
				<svg class="mode-icon" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
					<path
						fill-rule="evenodd"
						d="M3.43 2.524A41.29 41.29 0 0110 2c2.236 0 4.43.18 6.57.524 1.437.231 2.43 1.49 2.43 2.902v5.148c0 1.413-.993 2.67-2.43 2.902a41.202 41.202 0 01-5.183.501.78.78 0 00-.528.224l-3.579 3.58A.75.75 0 016 17.25v-3.443a41.033 41.033 0 01-2.57-.33C2.007 13.244 1 11.986 1 10.574V5.426c0-1.413.993-2.67 2.43-2.902z"
						clip-rule="evenodd"
					/>
				</svg>
				Chat
			</button>
		</div>
	</div>

	<!-- Search view -->
	{#if mode === 'search'}
		<div class="search-view">
			<!-- Full-page search input -->
			<div class="search-full-input-row">
				<svg class="search-full-icon" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
					<path
						fill-rule="evenodd"
						d="M9 3.5a5.5 5.5 0 100 11 5.5 5.5 0 000-11zM2 9a7 7 0 1112.452 4.391l3.328 3.329a.75.75 0 11-1.06 1.06l-3.329-3.328A7 7 0 012 9z"
						clip-rule="evenodd"
					/>
				</svg>

				<input
					bind:this={inputEl}
					bind:value={query}
					onkeydown={handleKeydown}
					type="text"
					placeholder="Search components, tables, screens, tokens..."
					class="search-full-input"
					aria-label="Search architecture knowledge base"
				/>

				{#if query}
					<button class="search-full-clear" onclick={clearQuery} aria-label="Clear search">
						<svg viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
							<path
								d="M6.28 5.22a.75.75 0 00-1.06 1.06L8.94 10l-3.72 3.72a.75.75 0 101.06 1.06L10 11.06l3.72 3.72a.75.75 0 101.06-1.06L11.06 10l3.72-3.72a.75.75 0 00-1.06-1.06L10 8.94 6.28 5.22z"
							/>
						</svg>
					</button>
				{/if}
			</div>

			<!-- Results (inline, not dropdown) -->
			{#if results.length > 0}
				<div class="search-full-results" role="listbox">
					<SearchResults
						{results}
						{selectedIndex}
						{lowQuality}
						onselect={navigateToResult}
						onaskai={openChat}
					/>
				</div>
			{:else if query.trim()}
				<div class="search-full-empty">
					<p>No results for "{query}"</p>
					<button class="search-full-ask-ai" onclick={openChat}>
						Ask the AI instead &rarr;
					</button>
				</div>
			{:else}
				<div class="search-full-hints">
					<p class="hints-title">Search tips</p>
					<ul class="hints-list">
						<li>Search by component name: <code>ComboSequencer</code></li>
						<li>Search by table: <code>reviews_table</code></li>
						<li>Search by concept: <code>spaced repetition</code></li>
						<li>Search by route: <code>/progress</code></li>
						<li>Search by purpose: <code>analytics retention</code></li>
					</ul>
				</div>
			{/if}
		</div>
	{/if}

	<!-- Chat view (inline prompt to open panel) -->
	{#if mode === 'chat' && !chatOpen}
		<div class="chat-prompt">
			<button class="chat-prompt-btn" onclick={() => (chatOpen = true)}>
				Open Architecture Assistant
			</button>
		</div>
	{/if}

	<!-- Chat panel (overlays) -->
	<ChatPanel open={chatOpen} onclose={closeChat} />
</div>

<style>
	.query-page {
		padding: 1rem;
		max-width: 48rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.query-page {
			padding: 1.5rem;
		}
	}

	/* ===== Header ===== */
	.query-header {
		margin-bottom: 1.5rem;
	}

	.query-title {
		font-size: 1.5rem;
		font-weight: 700;
		color: var(--color-text-primary);
	}

	@media (min-width: 640px) {
		.query-title {
			font-size: 1.875rem;
		}
	}

	.query-subtitle {
		margin-top: 0.25rem;
		font-size: 0.875rem;
		color: var(--color-text-secondary);
	}

	/* ===== Mode Toggle ===== */
	.mode-toggle {
		display: flex;
		gap: 0.25rem;
		margin-top: 1rem;
		padding: 0.25rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		width: fit-content;
	}

	.mode-btn {
		display: flex;
		align-items: center;
		gap: 0.375rem;
		padding: 0.5rem 1rem;
		min-height: 2.75rem;
		background: transparent;
		border: none;
		border-radius: 0.375rem;
		font-size: 0.875rem;
		font-weight: 500;
		color: var(--color-text-secondary);
		cursor: pointer;
		transition:
			color 0.15s ease,
			background-color 0.15s ease;
	}

	.mode-btn:hover {
		color: var(--color-text-primary);
	}

	.mode-btn.active {
		background: var(--color-surface-tertiary);
		color: var(--color-accent);
	}

	.mode-icon {
		width: 1rem;
		height: 1rem;
	}

	/* ===== Search View ===== */
	.search-view {
		margin-top: 0.5rem;
	}

	.search-full-input-row {
		display: flex;
		align-items: center;
		gap: 0.75rem;
		height: 3.25rem;
		padding: 0 1rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
		transition: border-color 0.15s ease;
	}

	.search-full-input-row:focus-within {
		border-color: var(--color-accent);
	}

	.search-full-icon {
		width: 1.25rem;
		height: 1.25rem;
		flex-shrink: 0;
		color: var(--color-text-muted);
	}

	.search-full-input {
		flex: 1;
		min-height: unset;
		min-width: 0;
		background: transparent;
		border: none;
		outline: none;
		color: var(--color-text-primary);
		font-size: 1rem;
	}

	.search-full-input::placeholder {
		color: var(--color-text-muted);
	}

	.search-full-clear {
		display: flex;
		align-items: center;
		justify-content: center;
		width: 1.75rem;
		height: 1.75rem;
		min-height: 1.75rem;
		min-width: 1.75rem;
		padding: 0;
		background: var(--color-surface-elevated);
		border: none;
		border-radius: 0.25rem;
		color: var(--color-text-secondary);
		cursor: pointer;
	}

	.search-full-clear:hover {
		background: var(--color-border-hover);
	}

	.search-full-clear svg {
		width: 1rem;
		height: 1rem;
	}

	/* ===== Full results (not dropdown) ===== */
	.search-full-results {
		margin-top: 0.75rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
		overflow: hidden;
	}

	/* ===== Empty state ===== */
	.search-full-empty {
		margin-top: 2rem;
		text-align: center;
		color: var(--color-text-secondary);
		font-size: 0.9375rem;
	}

	.search-full-empty p {
		margin-bottom: 1rem;
	}

	.search-full-ask-ai {
		display: inline-flex;
		align-items: center;
		min-height: 2.75rem;
		padding: 0.5rem 1.25rem;
		background: color-mix(in srgb, var(--color-accent) 15%, transparent);
		color: var(--color-accent-hover);
		border: 1px solid color-mix(in srgb, var(--color-accent) 30%, transparent);
		border-radius: 0.5rem;
		font-size: 0.875rem;
		font-weight: 500;
		cursor: pointer;
		transition:
			background-color 0.15s ease,
			border-color 0.15s ease;
	}

	.search-full-ask-ai:hover {
		background: color-mix(in srgb, var(--color-accent) 25%, transparent);
		border-color: var(--color-accent);
	}

	/* ===== Search hints ===== */
	.search-full-hints {
		margin-top: 2rem;
		padding: 1.25rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
	}

	.hints-title {
		font-size: 0.8125rem;
		font-weight: 600;
		color: var(--color-text-secondary);
		margin-bottom: 0.75rem;
	}

	.hints-list {
		list-style: none;
		padding: 0;
		margin: 0;
		display: flex;
		flex-direction: column;
		gap: 0.5rem;
	}

	.hints-list li {
		font-size: 0.8125rem;
		color: var(--color-text-muted);
		line-height: 1.5;
	}

	.hints-list code {
		padding: 0.125rem 0.375rem;
		background: var(--color-surface-tertiary);
		border-radius: 0.25rem;
		font-size: 0.75rem;
		color: var(--color-accent-hover);
	}

	/* ===== Chat prompt ===== */
	.chat-prompt {
		display: flex;
		justify-content: center;
		margin-top: 3rem;
	}

	.chat-prompt-btn {
		display: flex;
		align-items: center;
		min-height: 2.75rem;
		padding: 0.75rem 1.5rem;
		background: var(--color-accent);
		color: white;
		border: none;
		border-radius: 0.5rem;
		font-size: 0.9375rem;
		font-weight: 600;
		cursor: pointer;
		transition: background-color 0.15s ease;
	}

	.chat-prompt-btn:hover {
		background: var(--color-accent-hover);
	}
</style>
