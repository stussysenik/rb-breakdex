<!--
  Cluster Explorer — shows all components within a cluster, grouped by kind.

  Task 4.4: Filter by cluster, group by kind with section headers,
  each row shows name, truncated purpose, dependency count badge.
  Tappable links to /browse/{cluster}/{component}.
-->
<script lang="ts">
	import { page } from '$app/state';
	import { components, stats } from '$lib/data';
	import KindBadge from '$lib/components/KindBadge.svelte';
	import Breadcrumb from '$lib/components/Breadcrumb.svelte';
	import {
		getComponentsByCluster,
		shortName,
		humanize,
		truncate,
		clusterColor,
		clusterType,
		clusterTypeStyle
	} from '$lib/helpers';
	import type { Component, ComponentKind } from '$lib/types';

	const cluster = $derived(decodeURIComponent(page.params.cluster));
	const color = $derived(clusterColor(cluster));
	const type = $derived(clusterType(cluster));
	const typeStyle = $derived(clusterTypeStyle(type));

	/** All components in this cluster. */
	const clusterComponents = $derived(getComponentsByCluster(cluster));

	/** Components grouped by kind, sorted by group size descending. */
	const groupedByKind = $derived.by(() => {
		const groups = new Map<ComponentKind, Component[]>();
		for (const comp of clusterComponents) {
			const existing = groups.get(comp.kind) ?? [];
			existing.push(comp);
			groups.set(comp.kind, existing);
		}
		// Sort groups by size (largest first), then components by name within each group
		return [...groups.entries()]
			.sort((a, b) => b[1].length - a[1].length)
			.map(([kind, comps]) => ({
				kind,
				components: comps.sort((a, b) => shortName(a.name).localeCompare(shortName(b.name)))
			}));
	});

	/** Count dependencies for a component. */
	function depCount(comp: Component): number {
		return (comp.dependsOn?.length ?? 0) +
			(comp.readsFrom?.length ?? 0) +
			(comp.writesTo?.length ?? 0);
	}

	const crumbs = $derived([
		{ label: 'Home', href: '/' },
		{ label: 'Browse', href: '/browse' },
		{ label: humanize(cluster) }
	]);
</script>

<svelte:head>
	<title>{humanize(cluster)} - Breakdex</title>
</svelte:head>

<div class="cluster-page">
	<Breadcrumb {crumbs} />

	<header class="page-header">
		<div class="header-row">
			<h1 class="page-title" style:color={color.accent}>{humanize(cluster)}</h1>
			<span
				class="type-badge"
				style:color={typeStyle.color}
				style:border-color="{typeStyle.color}40"
				style:background-color="{typeStyle.color}15"
			>
				{typeStyle.label}
			</span>
		</div>
		<p class="page-subtitle">
			{clusterComponents.length} component{clusterComponents.length !== 1 ? 's' : ''}
		</p>
	</header>

	{#each groupedByKind as group}
		<section class="kind-section">
			<div class="kind-header">
				<KindBadge kind={group.kind} size="md" />
				<span class="kind-count">{group.components.length}</span>
			</div>

			<div class="component-list">
				{#each group.components as comp}
					<a
						href="/browse/{encodeURIComponent(cluster)}/{encodeURIComponent(comp.name)}"
						class="component-row"
					>
						<div class="comp-main">
							<span class="comp-name">{shortName(comp.name)}</span>
							{#if comp.purpose}
								<span class="comp-purpose">{truncate(comp.purpose, 80)}</span>
							{/if}
						</div>
						{#if depCount(comp) > 0}
							<span class="dep-badge" title="Dependencies + reads + writes">
								{depCount(comp)}
							</span>
						{/if}
						<span class="row-chevron" aria-hidden="true">\u203A</span>
					</a>
				{/each}
			</div>
		</section>
	{/each}

	{#if clusterComponents.length === 0}
		<div class="empty-state">
			<p>No components found in cluster "{cluster}".</p>
			<a href="/browse" class="back-link">\u2190 Back to clusters</a>
		</div>
	{/if}
</div>

<style>
	.cluster-page {
		padding: 1rem 1rem 5rem;
		max-width: 48rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.cluster-page {
			padding: 1.5rem 1.5rem 2rem;
		}
	}

	.page-header {
		margin-bottom: 1.25rem;
	}

	.header-row {
		display: flex;
		align-items: center;
		gap: 0.75rem;
		flex-wrap: wrap;
	}

	.page-title {
		font-size: 1.5rem;
		font-weight: 800;
		letter-spacing: -0.01em;
	}

	@media (min-width: 640px) {
		.page-title {
			font-size: 1.75rem;
		}
	}

	.type-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.125rem 0.5rem;
		font-size: 0.625rem;
		font-weight: 700;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		border: 1px solid;
		border-radius: 9999px;
		min-height: auto;
		min-width: auto;
	}

	.page-subtitle {
		margin-top: 0.25rem;
		font-size: 0.875rem;
		color: var(--color-text-secondary);
	}

	/* ── Kind sections ── */
	.kind-section {
		margin-bottom: 1.5rem;
	}

	.kind-header {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		margin-bottom: 0.5rem;
		padding-bottom: 0.375rem;
		border-bottom: 1px solid var(--color-border-default);
	}

	.kind-count {
		font-size: 0.75rem;
		font-weight: 600;
		color: var(--color-text-muted);
	}

	/* ── Component list ── */
	.component-list {
		display: flex;
		flex-direction: column;
		gap: 0.25rem;
	}

	.component-row {
		display: flex;
		align-items: center;
		gap: 0.75rem;
		padding: 0.75rem 0.875rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		text-decoration: none;
		color: inherit;
		transition: background-color 0.15s ease, border-color 0.15s ease;
		min-height: var(--touch-min);
	}

	.component-row:hover {
		background: var(--color-surface-tertiary);
		border-color: var(--color-border-hover);
	}

	.component-row:active {
		background: var(--color-surface-elevated);
	}

	.comp-main {
		flex: 1;
		min-width: 0;
		display: flex;
		flex-direction: column;
		gap: 0.125rem;
	}

	.comp-name {
		font-size: 0.875rem;
		font-weight: 600;
		color: var(--color-text-primary);
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
	}

	.comp-purpose {
		font-size: 0.75rem;
		color: var(--color-text-muted);
		line-height: 1.4;
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}

	.dep-badge {
		display: inline-flex;
		align-items: center;
		justify-content: center;
		min-width: 1.5rem;
		height: 1.5rem;
		padding: 0 0.375rem;
		font-size: 0.6875rem;
		font-weight: 700;
		border-radius: 9999px;
		background: var(--color-surface-tertiary);
		color: var(--color-text-secondary);
		flex-shrink: 0;
		font-variant-numeric: tabular-nums;
	}

	.row-chevron {
		font-size: 1.25rem;
		color: var(--color-text-muted);
		flex-shrink: 0;
	}

	/* ── Empty state ── */
	.empty-state {
		text-align: center;
		padding: 3rem 1rem;
		color: var(--color-text-muted);
	}

	.back-link {
		display: inline-flex;
		align-items: center;
		margin-top: 1rem;
		padding: 0.5rem 1rem;
		color: var(--color-accent);
		text-decoration: none;
		border-radius: 0.375rem;
		transition: background-color 0.15s ease;
	}

	.back-link:hover {
		background: rgba(99, 102, 241, 0.1);
	}
</style>
