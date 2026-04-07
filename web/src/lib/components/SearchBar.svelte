<!--
  SearchBar — persistent fuzzy search over the architecture knowledge base.

  Integrates into the layout header (desktop) or shows full-width on mobile.
  Uses Svelte 5 runes for reactive state and debounced search via $effect.
  Arrow keys, Enter, Escape for keyboard navigation.
-->
<script lang="ts">
	import { goto } from '$app/navigation';
	import { search, type SearchResult } from '$lib/search';
	import SearchResults from './SearchResults.svelte';

	/** Whether the input is focused / overlay is active */
	let active = $state(false);
	let query = $state('');
	let results = $state<SearchResult[]>([]);
	let selectedIndex = $state(-1);
	let inputEl = $state<HTMLInputElement | null>(null);

	/** Debounce timer handle */
	let debounceTimer = $state<ReturnType<typeof setTimeout> | undefined>(undefined);

	/** Debounced search — fires 100ms after last keystroke */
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

	/** Best score among results (lower = better in Fuse) */
	let bestScore = $derived(
		results.length > 0 && results[0].score != null ? results[0].score : 1
	);

	/** True when the best result is a poor match */
	let lowQuality = $derived(results.length > 0 && bestScore > 0.6);

	function handleKeydown(e: KeyboardEvent) {
		if (e.key === 'Escape') {
			active = false;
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

	function navigateToResult(result: SearchResult) {
		const comp = result.item.component;
		const cluster = encodeURIComponent(comp.cluster ?? 'Uncategorized');
		const name = encodeURIComponent(comp.name);
		goto(`/browse/${cluster}/${name}`);
		dismiss();
	}

	function dismiss() {
		active = false;
		query = '';
		results = [];
		selectedIndex = -1;
	}

	function clearQuery() {
		query = '';
		results = [];
		selectedIndex = -1;
		inputEl?.focus();
	}

	function openChat() {
		goto('/query?mode=chat');
		dismiss();
	}
</script>

<div class="search-wrapper" class:active>
	<!-- Backdrop on mobile when search is active -->
	{#if active}
		<!-- svelte-ignore a11y_no_static_element_interactions -->
		<div class="search-backdrop" onclick={dismiss} onkeydown={() => {}}></div>
	{/if}

	<div class="search-container" class:active>
		<div class="search-input-row">
			<svg class="search-icon" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
				<path
					fill-rule="evenodd"
					d="M9 3.5a5.5 5.5 0 100 11 5.5 5.5 0 000-11zM2 9a7 7 0 1112.452 4.391l3.328 3.329a.75.75 0 11-1.06 1.06l-3.329-3.328A7 7 0 012 9z"
					clip-rule="evenodd"
				/>
			</svg>

			<input
				bind:this={inputEl}
				bind:value={query}
				onfocus={() => (active = true)}
				onkeydown={handleKeydown}
				type="text"
				placeholder="Search components, tables, screens..."
				class="search-input"
				aria-label="Search architecture knowledge base"
				aria-expanded={active && results.length > 0}
				aria-controls="search-results-dropdown"
				role="combobox"
				aria-autocomplete="list"
				aria-activedescendant={selectedIndex >= 0
					? `search-result-${selectedIndex}`
					: undefined}
			/>

			{#if query}
				<button class="search-clear" onclick={clearQuery} aria-label="Clear search">
					<svg viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
						<path
							d="M6.28 5.22a.75.75 0 00-1.06 1.06L8.94 10l-3.72 3.72a.75.75 0 101.06 1.06L10 11.06l3.72 3.72a.75.75 0 101.06-1.06L11.06 10l3.72-3.72a.75.75 0 00-1.06-1.06L10 8.94 6.28 5.22z"
						/>
					</svg>
				</button>
			{/if}
		</div>

		{#if active && (results.length > 0 || (query.trim() && results.length === 0))}
			<div id="search-results-dropdown" class="search-dropdown" role="listbox">
				{#if results.length > 0}
					<SearchResults
						{results}
						{selectedIndex}
						{lowQuality}
						onselect={navigateToResult}
						onaskai={openChat}
					/>
				{:else if query.trim()}
					<div class="search-empty">
						<p>No results for "{query}"</p>
						<button class="search-ask-ai" onclick={openChat}>
							Ask the AI instead &rarr;
						</button>
					</div>
				{/if}
			</div>
		{/if}
	</div>
</div>

<style>
	.search-wrapper {
		position: relative;
		width: 100%;
	}

	/* ===== Backdrop (mobile overlay) ===== */
	.search-backdrop {
		display: none;
	}

	@media (max-width: 1023px) {
		.search-wrapper.active .search-backdrop {
			display: block;
			position: fixed;
			inset: 0;
			z-index: 40;
			background: rgba(0, 0, 0, 0.6);
		}
	}

	/* ===== Container ===== */
	.search-container {
		position: relative;
		z-index: 45;
		width: 100%;
	}

	@media (min-width: 1024px) {
		.search-container {
			max-width: 28rem;
		}
	}

	/* ===== Input row ===== */
	.search-input-row {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		height: 2.75rem; /* 44px touch target */
		padding: 0 0.75rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		transition:
			border-color 0.15s ease,
			background-color 0.15s ease;
	}

	.search-container.active .search-input-row {
		border-color: var(--color-accent);
		background: var(--color-surface-tertiary);
	}

	.search-icon {
		width: 1rem;
		height: 1rem;
		flex-shrink: 0;
		color: var(--color-text-muted);
	}

	.search-input {
		flex: 1;
		min-height: unset;
		min-width: 0;
		background: transparent;
		border: none;
		outline: none;
		color: var(--color-text-primary);
		font-size: 0.875rem;
		line-height: 1.5;
	}

	.search-input::placeholder {
		color: var(--color-text-muted);
	}

	.search-clear {
		display: flex;
		align-items: center;
		justify-content: center;
		width: 1.5rem;
		height: 1.5rem;
		min-height: 1.5rem;
		min-width: 1.5rem;
		padding: 0;
		border: none;
		border-radius: 0.25rem;
		background: var(--color-surface-elevated);
		color: var(--color-text-secondary);
		cursor: pointer;
		transition: background-color 0.15s ease;
	}

	.search-clear:hover {
		background: var(--color-border-hover);
	}

	.search-clear svg {
		width: 0.875rem;
		height: 0.875rem;
	}

	/* ===== Dropdown ===== */
	.search-dropdown {
		position: absolute;
		top: calc(100% + 0.25rem);
		left: 0;
		right: 0;
		max-height: min(60vh, 28rem);
		overflow-y: auto;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		box-shadow: 0 8px 24px rgba(0, 0, 0, 0.4);
	}

	@media (max-width: 1023px) {
		.search-dropdown {
			position: fixed;
			top: 3.5rem;
			left: 0.5rem;
			right: 0.5rem;
			max-height: 70vh;
		}
	}

	/* ===== Empty state ===== */
	.search-empty {
		padding: 1.5rem;
		text-align: center;
		color: var(--color-text-secondary);
		font-size: 0.875rem;
	}

	.search-empty p {
		margin-bottom: 0.75rem;
	}

	.search-ask-ai {
		display: inline-flex;
		align-items: center;
		min-height: 2.75rem;
		padding: 0.5rem 1rem;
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

	.search-ask-ai:hover {
		background: color-mix(in srgb, var(--color-accent) 25%, transparent);
		border-color: var(--color-accent);
	}
</style>
