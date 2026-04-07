<!--
  Dashboard — system overview with identity, stats, and cluster cards.

  Tasks 4.1 (cluster grid), 4.2 (stats section), 4.3 (identity facets), 4.5 (card styling).
  Mobile-first: 1 column phone, 2 tablet, 3 desktop. Dark zinc-900/950 theme.
-->
<script lang="ts">
	import { components, stats } from '$lib/data';
	import KindBadge from '$lib/components/KindBadge.svelte';
	import {
		clusterColor,
		clusterType,
		clusterTypeStyle,
		humanize
	} from '$lib/helpers';
	import type { ComponentKind } from '$lib/types';

	/** Cluster card data structure — derived from stats + component data. */
	interface ClusterCard {
		name: string;
		count: number;
		kinds: ComponentKind[];
		type: ReturnType<typeof clusterType>;
		typeStyle: ReturnType<typeof clusterTypeStyle>;
		color: ReturnType<typeof clusterColor>;
	}

	const clusterCards: ClusterCard[] = $derived.by(() => {
		return Object.entries(stats.clusters)
			.map(([name, info]) => ({
				name,
				count: info.count,
				kinds: info.kinds as ComponentKind[],
				type: clusterType(name),
				typeStyle: clusterTypeStyle(clusterType(name)),
				color: clusterColor(name)
			}))
			.sort((a, b) => b.count - a.count);
	});

	/** System stat items for the overview row. */
	const statItems = $derived([
		{ label: 'Components', value: stats.totalComponents, icon: '\u2B22' },
		{ label: 'Tables', value: stats.totalTables, icon: '\u2637' },
		{ label: 'Screens', value: stats.totalScreens, icon: '\u25A3' },
		{ label: 'Tokens', value: stats.totalTokens, icon: '\u25C6' },
		{ label: 'Animations', value: stats.totalAnimations, icon: '\u2726' },
		{ label: 'Edges', value: stats.totalEdges, icon: '\u2194' }
	]);
</script>

<svelte:head>
	<title>Breakdex</title>
</svelte:head>

<div class="dashboard">
	<!-- Task 4.3: Identity facets -->
	<header class="identity">
		<h1 class="identity-title">Breakdex</h1>
		<p class="identity-tagline">
			Video-first spaced-repetition practice engine for breakdancers
		</p>
		<div class="identity-meta">
			<span class="meta-chip">Flutter / Dart</span>
			<span class="meta-chip">Offline-first</span>
			<span class="meta-chip">FSRS 2.0</span>
			<span class="meta-chip">{stats.totalClusters} clusters</span>
		</div>
	</header>

	<!-- Task 4.2: System stats section -->
	<section class="stats-row" aria-label="System statistics">
		{#each statItems as stat}
			<div class="stat-cell">
				<span class="stat-icon" aria-hidden="true">{stat.icon}</span>
				<span class="stat-value">{stat.value}</span>
				<span class="stat-label">{stat.label}</span>
			</div>
		{/each}
	</section>

	<!-- Task 4.1 + 4.5: Cluster cards grid -->
	<section class="clusters-section" aria-label="Architecture clusters">
		<h2 class="section-heading">Clusters</h2>
		<div class="cluster-grid">
			{#each clusterCards as card}
				<a
					href="/browse/{encodeURIComponent(card.name)}"
					class="cluster-card"
					style:--card-accent={card.color.accent}
					style:--card-bg={card.color.bg}
					style:--card-border={card.color.border}
				>
					<div class="card-header">
						<h3 class="card-name">{humanize(card.name)}</h3>
						<span
							class="card-type-badge"
							style:color={card.typeStyle.color}
							style:border-color="{card.typeStyle.color}40"
							style:background-color="{card.typeStyle.color}15"
						>
							{card.typeStyle.label}
						</span>
					</div>

					<div class="card-count">
						<span class="count-number">{card.count}</span>
						<span class="count-label">component{card.count !== 1 ? 's' : ''}</span>
					</div>

					<div class="card-kinds">
						{#each card.kinds as kind}
							<KindBadge {kind} />
						{/each}
					</div>
				</a>
			{/each}
		</div>
	</section>
</div>

<style>
	/* ── Dashboard container ── */
	.dashboard {
		padding: 1rem 1rem 5rem;
		max-width: 72rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.dashboard {
			padding: 1.5rem 1.5rem 2rem;
		}
	}

	@media (min-width: 1024px) {
		.dashboard {
			padding: 2rem 2rem 2rem;
		}
	}

	/* ── Identity facets ── */
	.identity {
		margin-bottom: 1.5rem;
	}

	.identity-title {
		font-size: 1.75rem;
		font-weight: 800;
		color: var(--color-text-primary);
		letter-spacing: -0.025em;
	}

	@media (min-width: 640px) {
		.identity-title {
			font-size: 2.25rem;
		}
	}

	.identity-tagline {
		margin-top: 0.375rem;
		font-size: 0.9375rem;
		color: var(--color-text-secondary);
		line-height: 1.5;
	}

	.identity-meta {
		display: flex;
		flex-wrap: wrap;
		gap: 0.375rem;
		margin-top: 0.75rem;
	}

	.meta-chip {
		display: inline-flex;
		align-items: center;
		padding: 0.1875rem 0.5rem;
		font-size: 0.6875rem;
		font-weight: 600;
		color: var(--color-text-muted);
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 9999px;
		min-height: auto;
		min-width: auto;
	}

	/* ── Stats row ── */
	.stats-row {
		display: grid;
		grid-template-columns: repeat(3, 1fr);
		gap: 0.5rem;
		margin-bottom: 1.5rem;
		padding: 0.75rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
	}

	@media (min-width: 640px) {
		.stats-row {
			grid-template-columns: repeat(6, 1fr);
			gap: 0.75rem;
			padding: 1rem;
		}
	}

	.stat-cell {
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 0.125rem;
		padding: 0.5rem 0.25rem;
	}

	.stat-icon {
		font-size: 1rem;
		color: var(--color-accent);
		line-height: 1;
	}

	.stat-value {
		font-size: 1.375rem;
		font-weight: 800;
		color: var(--color-text-primary);
		line-height: 1.2;
		font-variant-numeric: tabular-nums;
	}

	.stat-label {
		font-size: 0.625rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.06em;
		color: var(--color-text-muted);
	}

	/* ── Section heading ── */
	.section-heading {
		font-size: 1rem;
		font-weight: 700;
		color: var(--color-text-primary);
		margin-bottom: 0.75rem;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		font-size: 0.75rem;
	}

	/* ── Cluster grid ── */
	.cluster-grid {
		display: grid;
		grid-template-columns: 1fr;
		gap: 0.75rem;
	}

	@media (min-width: 640px) {
		.cluster-grid {
			grid-template-columns: repeat(2, 1fr);
		}
	}

	@media (min-width: 1024px) {
		.cluster-grid {
			grid-template-columns: repeat(3, 1fr);
		}
	}

	/* ── Cluster card ── */
	.cluster-card {
		display: flex;
		flex-direction: column;
		gap: 0.625rem;
		padding: 1rem;
		background: var(--card-bg);
		border: 1px solid var(--card-border);
		border-radius: 0.75rem;
		text-decoration: none;
		color: inherit;
		transition: background-color 0.15s ease, border-color 0.15s ease, transform 0.1s ease;
		min-height: var(--touch-min);
		cursor: pointer;
	}

	.cluster-card:hover {
		border-color: var(--card-accent);
		background: color-mix(in srgb, var(--card-bg) 80%, var(--card-accent) 5%);
	}

	.cluster-card:active {
		transform: scale(0.985);
	}

	.card-header {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 0.5rem;
	}

	.card-name {
		font-size: 1rem;
		font-weight: 700;
		color: var(--color-text-primary);
		min-width: 0;
	}

	.card-type-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.125rem 0.5rem;
		font-size: 0.625rem;
		font-weight: 700;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		border: 1px solid;
		border-radius: 9999px;
		white-space: nowrap;
		min-height: auto;
		min-width: auto;
	}

	.card-count {
		display: flex;
		align-items: baseline;
		gap: 0.375rem;
	}

	.count-number {
		font-size: 1.5rem;
		font-weight: 800;
		color: var(--card-accent);
		font-variant-numeric: tabular-nums;
		line-height: 1;
	}

	.count-label {
		font-size: 0.75rem;
		color: var(--color-text-muted);
	}

	.card-kinds {
		display: flex;
		flex-wrap: wrap;
		gap: 0.25rem;
	}
</style>
