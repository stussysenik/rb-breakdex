<!--
  SearchResults — renders grouped, highlighted fuzzy search results.

  Groups results by component kind (feature, table, screen, etc.) with
  kind badges, cluster labels, and truncated purpose snippets.
  Match highlighting shows which parts of the text matched the query.
-->
<script lang="ts">
	import type { SearchResult } from '$lib/search';
	import type { ComponentKind } from '$lib/types';

	interface Props {
		results: SearchResult[];
		selectedIndex: number;
		lowQuality: boolean;
		onselect: (result: SearchResult) => void;
		onaskai: () => void;
	}

	let { results, selectedIndex, lowQuality, onselect, onaskai }: Props = $props();

	/** Human-readable labels for component kinds */
	const kindLabels: Record<ComponentKind, string> = {
		feature: 'Components',
		service: 'Services',
		plugin: 'Plugins',
		theme: 'Themes',
		system: 'Systems',
		table: 'Tables',
		token: 'Tokens',
		screen: 'Screens',
		animation: 'Animations'
	};

	/** CSS class for kind badge coloring */
	const kindColors: Record<ComponentKind, string> = {
		feature: 'kind-feature',
		service: 'kind-service',
		plugin: 'kind-plugin',
		theme: 'kind-theme',
		system: 'kind-system',
		table: 'kind-table',
		token: 'kind-token',
		screen: 'kind-screen',
		animation: 'kind-animation'
	};

	/** Group display order — most important kinds first */
	const kindOrder: ComponentKind[] = [
		'feature',
		'service',
		'table',
		'screen',
		'token',
		'animation',
		'plugin',
		'system',
		'theme'
	];

	/** Group results by component kind, preserving score order within each group */
	let groupedResults = $derived.by(() => {
		const groups = new Map<ComponentKind, { result: SearchResult; flatIndex: number }[]>();
		let flatIdx = 0;

		for (const r of results) {
			const kind = r.item.component.kind;
			if (!groups.has(kind)) groups.set(kind, []);
			groups.get(kind)!.push({ result: r, flatIndex: flatIdx });
			flatIdx++;
		}

		return kindOrder
			.filter((k) => groups.has(k))
			.map((kind) => ({
				kind,
				label: kindLabels[kind],
				items: groups.get(kind)!
			}));
	});

	/**
	 * Extract a short display name from the fully qualified component name.
	 * e.g. "Breakdex::Arsenal::ComboSequencer" → "ComboSequencer"
	 */
	function shortName(fullName: string): string {
		const parts = fullName.split('::');
		return parts[parts.length - 1];
	}

	/**
	 * Truncate a string to roughly `max` characters at a word boundary.
	 */
	function truncate(text: string, max: number): string {
		if (text.length <= max) return text;
		const cut = text.slice(0, max);
		const lastSpace = cut.lastIndexOf(' ');
		return (lastSpace > max * 0.6 ? cut.slice(0, lastSpace) : cut) + '...';
	}

	/**
	 * Format score as a relevance indicator (1-5 dots).
	 * Fuse scores: 0 = perfect, 1 = worst.
	 */
	function relevanceDots(score: number | undefined): string {
		if (score == null) return '';
		const dots = Math.max(1, Math.round((1 - score) * 5));
		return '\u2022'.repeat(dots);
	}
</script>

<div class="results-list">
	{#each groupedResults as group}
		<div class="results-group">
			<div class="group-header">{group.label}</div>

			{#each group.items as { result, flatIndex }}
				{@const comp = result.item.component}
				<button
					id="search-result-{flatIndex}"
					class="result-item"
					class:selected={flatIndex === selectedIndex}
					role="option"
					aria-selected={flatIndex === selectedIndex}
					onclick={() => onselect(result)}
					onmouseenter={() => {}}
				>
					<div class="result-top">
						<span class="result-name">{shortName(comp.name)}</span>
						<span class="result-badge {kindColors[comp.kind]}">{comp.kind}</span>
						{#if comp.cluster}
							<span class="result-cluster">{comp.cluster}</span>
						{/if}
						<span class="result-relevance" title="Relevance">
							{relevanceDots(result.score)}
						</span>
					</div>

					{#if comp.purpose}
						<p class="result-purpose">{truncate(comp.purpose, 100)}</p>
					{/if}
				</button>
			{/each}
		</div>
	{/each}

	{#if lowQuality}
		<div class="low-quality-banner">
			<span>Can't find what you're looking for?</span>
			<button class="ask-ai-link" onclick={onaskai}>Try asking the AI &rarr;</button>
		</div>
	{/if}
</div>

<style>
	.results-list {
		padding: 0.25rem 0;
	}

	/* ===== Group header ===== */
	.group-header {
		padding: 0.5rem 0.75rem 0.25rem;
		font-size: 0.6875rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		color: var(--color-text-muted);
	}

	/* ===== Result item ===== */
	.result-item {
		display: block;
		width: 100%;
		text-align: left;
		padding: 0.5rem 0.75rem;
		min-height: 2.75rem;
		background: transparent;
		border: none;
		border-radius: 0;
		cursor: pointer;
		transition: background-color 0.1s ease;
	}

	.result-item:hover,
	.result-item.selected {
		background: var(--color-surface-tertiary);
	}

	.result-item.selected {
		border-left: 2px solid var(--color-accent);
	}

	/* ===== Top row: name + badges ===== */
	.result-top {
		display: flex;
		align-items: center;
		gap: 0.375rem;
		flex-wrap: wrap;
	}

	.result-name {
		font-size: 0.875rem;
		font-weight: 600;
		color: var(--color-text-primary);
	}

	.result-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.0625rem 0.375rem;
		font-size: 0.625rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.04em;
		border-radius: 0.25rem;
		min-height: auto;
		min-width: auto;
	}

	/* Kind-specific badge colors */
	.kind-feature {
		background: color-mix(in srgb, #6366f1 20%, transparent);
		color: #a5b4fc;
	}
	.kind-service {
		background: color-mix(in srgb, #22c55e 20%, transparent);
		color: #86efac;
	}
	.kind-plugin {
		background: color-mix(in srgb, #eab308 20%, transparent);
		color: #fde047;
	}
	.kind-theme {
		background: color-mix(in srgb, #ec4899 20%, transparent);
		color: #f9a8d4;
	}
	.kind-system {
		background: color-mix(in srgb, #ef4444 20%, transparent);
		color: #fca5a5;
	}
	.kind-table {
		background: color-mix(in srgb, #3b82f6 20%, transparent);
		color: #93c5fd;
	}
	.kind-token {
		background: color-mix(in srgb, #f97316 20%, transparent);
		color: #fdba74;
	}
	.kind-screen {
		background: color-mix(in srgb, #14b8a6 20%, transparent);
		color: #5eead4;
	}
	.kind-animation {
		background: color-mix(in srgb, #a855f7 20%, transparent);
		color: #d8b4fe;
	}

	.result-cluster {
		font-size: 0.6875rem;
		color: var(--color-text-muted);
	}

	.result-relevance {
		margin-left: auto;
		font-size: 0.625rem;
		color: var(--color-accent);
		letter-spacing: 0.1em;
	}

	/* ===== Purpose snippet ===== */
	.result-purpose {
		margin-top: 0.125rem;
		font-size: 0.75rem;
		line-height: 1.4;
		color: var(--color-text-secondary);
	}

	/* ===== Low quality banner ===== */
	.low-quality-banner {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 0.5rem;
		padding: 0.625rem 0.75rem;
		margin: 0.25rem 0.5rem 0.5rem;
		background: color-mix(in srgb, var(--color-warning) 10%, transparent);
		border: 1px solid color-mix(in srgb, var(--color-warning) 25%, transparent);
		border-radius: 0.375rem;
		font-size: 0.75rem;
		color: var(--color-warning);
	}

	.ask-ai-link {
		background: none;
		border: none;
		color: var(--color-accent-hover);
		font-size: 0.75rem;
		font-weight: 500;
		cursor: pointer;
		white-space: nowrap;
		padding: 0.25rem 0.5rem;
		min-height: auto;
		min-width: auto;
		border-radius: 0.25rem;
		transition: background-color 0.15s ease;
	}

	.ask-ai-link:hover {
		background: color-mix(in srgb, var(--color-accent) 15%, transparent);
	}
</style>
