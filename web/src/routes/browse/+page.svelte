<!--
  Browse index — lists all clusters with component counts.

  Serves as a landing page for /browse, providing the same cluster
  navigation as the dashboard but in a more compact list format.
-->
<script lang="ts">
	import { stats } from '$lib/data';
	import KindBadge from '$lib/components/KindBadge.svelte';
	import {
		clusterColor,
		clusterType,
		clusterTypeStyle,
		humanize
	} from '$lib/helpers';
	import type { ComponentKind } from '$lib/types';

	const clusters = $derived.by(() => {
		return Object.entries(stats.clusters)
			.map(([name, info]) => ({
				name,
				count: info.count,
				kinds: info.kinds as ComponentKind[],
				type: clusterType(name),
				typeStyle: clusterTypeStyle(clusterType(name)),
				color: clusterColor(name)
			}))
			.sort((a, b) => a.name.localeCompare(b.name));
	});
</script>

<svelte:head>
	<title>Browse - Breakdex</title>
</svelte:head>

<div class="browse-page">
	<header class="page-header">
		<h1 class="page-title">Browse</h1>
		<p class="page-subtitle">
			{stats.totalClusters} clusters, {stats.totalComponents} components
		</p>
	</header>

	<!-- Quick-access links to specialized browsers -->
	<div class="quick-links">
		<a href="/browse/stores" class="quick-link">
			<span class="quick-icon" aria-hidden="true">&#x2637;</span>
			<span class="quick-label">Stores</span>
			<span class="quick-count">{stats.totalTables}</span>
		</a>
		<a href="/browse/screens" class="quick-link">
			<span class="quick-icon" aria-hidden="true">&#x25A3;</span>
			<span class="quick-label">Screens</span>
			<span class="quick-count">{stats.totalScreens}</span>
		</a>
		<a href="/browse/tokens" class="quick-link">
			<span class="quick-icon" aria-hidden="true">&#x25C6;</span>
			<span class="quick-label">Tokens</span>
			<span class="quick-count">{stats.totalTokens}</span>
		</a>
		<a href="/browse/animations" class="quick-link">
			<span class="quick-icon" aria-hidden="true">&#x2726;</span>
			<span class="quick-label">Animations</span>
			<span class="quick-count">{stats.totalAnimations}</span>
		</a>
	</div>

	<h2 class="list-heading">All Clusters</h2>

	<div class="cluster-list">
		{#each clusters as cluster}
			<a
				href="/browse/{encodeURIComponent(cluster.name)}"
				class="cluster-row"
				style:--row-accent={cluster.color.accent}
				style:--row-border={cluster.color.border}
			>
				<div class="row-indicator" style:background-color={cluster.color.accent}></div>
				<div class="row-content">
					<div class="row-main">
						<h3 class="row-name">{humanize(cluster.name)}</h3>
						<span
							class="row-type"
							style:color={cluster.typeStyle.color}
						>
							{cluster.typeStyle.label}
						</span>
					</div>
					<div class="row-meta">
						<span class="row-count">{cluster.count} component{cluster.count !== 1 ? 's' : ''}</span>
						<div class="row-kinds">
							{#each cluster.kinds as kind}
								<KindBadge {kind} />
							{/each}
						</div>
					</div>
				</div>
				<span class="row-chevron" aria-hidden="true">\u203A</span>
			</a>
		{/each}
	</div>
</div>

<style>
	.browse-page {
		padding: 1rem 1rem 5rem;
		max-width: 48rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.browse-page {
			padding: 1.5rem 1.5rem 2rem;
		}
	}

	.page-header {
		margin-bottom: 1.25rem;
	}

	.page-title {
		font-size: 1.75rem;
		font-weight: 800;
		color: var(--color-text-primary);
	}

	.page-subtitle {
		margin-top: 0.25rem;
		font-size: 0.875rem;
		color: var(--color-text-secondary);
	}

	/* ── Quick links ── */
	.quick-links {
		display: grid;
		grid-template-columns: repeat(2, 1fr);
		gap: 0.5rem;
		margin-bottom: 1.5rem;
	}

	@media (min-width: 640px) {
		.quick-links {
			grid-template-columns: repeat(4, 1fr);
		}
	}

	.quick-link {
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 0.25rem;
		padding: 0.75rem 0.5rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.625rem;
		text-decoration: none;
		color: inherit;
		transition: background-color 0.15s ease, border-color 0.15s ease;
		min-height: var(--touch-min);
	}

	.quick-link:hover {
		background: var(--color-surface-tertiary);
		border-color: var(--color-accent);
	}

	.quick-icon {
		font-size: 1.25rem;
		color: var(--color-accent);
	}

	.quick-label {
		font-size: 0.75rem;
		font-weight: 600;
		color: var(--color-text-primary);
	}

	.quick-count {
		font-size: 0.6875rem;
		font-weight: 700;
		color: var(--color-text-muted);
		font-variant-numeric: tabular-nums;
	}

	/* ── List heading ── */
	.list-heading {
		font-size: 0.75rem;
		font-weight: 700;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		color: var(--color-text-muted);
		margin-bottom: 0.625rem;
	}

	.cluster-list {
		display: flex;
		flex-direction: column;
		gap: 0.5rem;
	}

	.cluster-row {
		display: flex;
		align-items: center;
		gap: 0.75rem;
		padding: 0.875rem 1rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.625rem;
		text-decoration: none;
		color: inherit;
		transition: background-color 0.15s ease, border-color 0.15s ease;
		min-height: var(--touch-min);
	}

	.cluster-row:hover {
		border-color: var(--row-border);
		background: var(--color-surface-tertiary);
	}

	.cluster-row:active {
		background: var(--color-surface-elevated);
	}

	.row-indicator {
		width: 3px;
		height: 2rem;
		border-radius: 9999px;
		flex-shrink: 0;
	}

	.row-content {
		flex: 1;
		min-width: 0;
		display: flex;
		flex-direction: column;
		gap: 0.375rem;
	}

	.row-main {
		display: flex;
		align-items: center;
		gap: 0.5rem;
	}

	.row-name {
		font-size: 0.9375rem;
		font-weight: 700;
		color: var(--color-text-primary);
	}

	.row-type {
		font-size: 0.625rem;
		font-weight: 700;
		text-transform: uppercase;
		letter-spacing: 0.05em;
	}

	.row-meta {
		display: flex;
		align-items: center;
		gap: 0.5rem;
	}

	.row-count {
		font-size: 0.75rem;
		color: var(--color-text-muted);
	}

	.row-kinds {
		display: flex;
		gap: 0.25rem;
	}

	.row-chevron {
		font-size: 1.25rem;
		color: var(--color-text-muted);
		flex-shrink: 0;
	}
</style>
