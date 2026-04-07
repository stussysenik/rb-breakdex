<!--
  Screen Catalog — all screens grouped by tab vs modal.

  Task 5.7: Shows routes, view modes, interactions for each screen.
  Grouped into Tab Screens and Modal Screens.
-->
<script lang="ts">
	import { components } from '$lib/data';
	import Breadcrumb from '$lib/components/Breadcrumb.svelte';
	import KindBadge from '$lib/components/KindBadge.svelte';
	import { shortName, humanize } from '$lib/helpers';
	import type { Component } from '$lib/types';

	const screens = $derived(
		components
			.filter((c) => c.kind === 'screen')
			.sort((a, b) => shortName(a.name).localeCompare(shortName(b.name)))
	);

	const tabScreens = $derived(screens.filter((s) => !s.modal));
	const modalScreens = $derived(screens.filter((s) => s.modal));

	const crumbs = [
		{ label: 'Home', href: '/' },
		{ label: 'Browse', href: '/browse' },
		{ label: 'Screens' }
	];
</script>

<svelte:head>
	<title>Screen Catalog - Breakdex</title>
</svelte:head>

<div class="screens-page">
	<Breadcrumb {crumbs} />

	<header class="page-header">
		<h1 class="page-title">Screen Catalog</h1>
		<p class="page-subtitle">
			{screens.length} screens: {tabScreens.length} tabs, {modalScreens.length} modals
		</p>
	</header>

	<!-- Tab screens -->
	{#if tabScreens.length > 0}
		<section class="screen-group">
			<div class="group-header">
				<h2 class="group-name">Tab Screens</h2>
				<span class="group-count">{tabScreens.length}</span>
			</div>
			{#each tabScreens as screen}
				{@render screenCard(screen)}
			{/each}
		</section>
	{/if}

	<!-- Modal screens -->
	{#if modalScreens.length > 0}
		<section class="screen-group">
			<div class="group-header">
				<h2 class="group-name">Modal Screens</h2>
				<span class="group-count">{modalScreens.length}</span>
			</div>
			{#each modalScreens as screen}
				{@render screenCard(screen)}
			{/each}
		</section>
	{/if}
</div>

{#snippet screenCard(screen: Component)}
	<a
		href="/browse/{encodeURIComponent(screen.cluster ?? 'unclustered')}/{encodeURIComponent(screen.name)}"
		class="screen-card"
	>
		<div class="screen-header">
			<span class="screen-name">{shortName(screen.name)}</span>
			<span class="screen-type-indicator">
				{screen.modal ? 'Modal' : 'Tab'}
			</span>
		</div>

		{#if screen.purpose}
			<p class="screen-purpose">{screen.purpose}</p>
		{/if}

		<div class="screen-details">
			{#if screen.routes && screen.routes.length > 0}
				<div class="detail-row">
					<span class="detail-label">Routes:</span>
					<div class="detail-chips">
						{#each screen.routes as route}
							<code class="route-chip">{route}</code>
						{/each}
					</div>
				</div>
			{/if}

			{#if screen.viewModes && screen.viewModes.length > 0}
				<div class="detail-row">
					<span class="detail-label">View Modes:</span>
					<div class="detail-chips">
						{#each screen.viewModes as mode}
							<span class="mode-chip">{mode}</span>
						{/each}
					</div>
				</div>
			{/if}

			{#if screen.interactions && screen.interactions.length > 0}
				<div class="detail-row">
					<span class="detail-label">Interactions:</span>
					<div class="detail-chips">
						{#each screen.interactions as interaction}
							<span class="interaction-chip">{interaction.replace(/_/g, ' ')}</span>
						{/each}
					</div>
				</div>
			{/if}

			{#if screen.emptyState}
				<div class="detail-row">
					<span class="detail-label">Empty:</span>
					<span class="empty-text">"{screen.emptyState}"</span>
				</div>
			{/if}
		</div>

		{#if screen.status && screen.status.length > 0}
			<div class="screen-status">
				{#each screen.status as s}
					<span class="status-chip">{s}</span>
				{/each}
			</div>
		{/if}
	</a>
{/snippet}

<style>
	.screens-page {
		padding: 1rem 1rem 5rem;
		max-width: 56rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.screens-page {
			padding: 1.5rem 1.5rem 2rem;
		}
	}

	.page-header {
		margin-bottom: 1.25rem;
	}

	.page-title {
		font-size: 1.5rem;
		font-weight: 800;
		color: var(--color-text-primary);
	}

	.page-subtitle {
		margin-top: 0.25rem;
		font-size: 0.875rem;
		color: var(--color-text-secondary);
	}

	/* ── Groups ── */
	.screen-group {
		margin-bottom: 2rem;
	}

	.group-header {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		margin-bottom: 0.625rem;
		padding-bottom: 0.375rem;
		border-bottom: 1px solid var(--color-border-default);
	}

	.group-name {
		font-size: 0.875rem;
		font-weight: 700;
		color: var(--color-text-primary);
	}

	.group-count {
		font-size: 0.6875rem;
		font-weight: 700;
		padding: 0.0625rem 0.375rem;
		background: var(--color-surface-tertiary);
		color: var(--color-text-muted);
		border-radius: 9999px;
	}

	/* ── Screen card ── */
	.screen-card {
		display: block;
		padding: 0.875rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		margin-bottom: 0.5rem;
		text-decoration: none;
		color: inherit;
		transition: background-color 0.15s ease, border-color 0.15s ease;
		min-height: var(--touch-min);
	}

	.screen-card:hover {
		background: var(--color-surface-tertiary);
		border-color: var(--color-border-hover);
	}

	.screen-header {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 0.5rem;
		margin-bottom: 0.25rem;
	}

	.screen-name {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.875rem;
		font-weight: 700;
		color: var(--color-text-primary);
	}

	.screen-type-indicator {
		font-size: 0.625rem;
		font-weight: 700;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		padding: 0.0625rem 0.375rem;
		border-radius: 0.25rem;
		min-height: auto;
		min-width: auto;
		background: rgba(45, 212, 191, 0.12);
		color: #2dd4bf;
	}

	.screen-purpose {
		font-size: 0.75rem;
		color: var(--color-text-muted);
		line-height: 1.4;
		margin: 0 0 0.5rem;
	}

	/* ── Details ── */
	.screen-details {
		display: flex;
		flex-direction: column;
		gap: 0.375rem;
	}

	.detail-row {
		display: flex;
		align-items: baseline;
		gap: 0.375rem;
		flex-wrap: wrap;
	}

	.detail-label {
		font-size: 0.6875rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.04em;
		color: var(--color-text-muted);
		flex-shrink: 0;
	}

	.detail-chips {
		display: flex;
		flex-wrap: wrap;
		gap: 0.25rem;
	}

	.route-chip {
		display: inline-flex;
		align-items: center;
		padding: 0.0625rem 0.375rem;
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.6875rem;
		background: var(--color-surface-tertiary);
		color: var(--color-text-secondary);
		border-radius: 0.25rem;
		min-height: auto;
		min-width: auto;
	}

	.mode-chip, .interaction-chip {
		display: inline-flex;
		align-items: center;
		padding: 0.0625rem 0.375rem;
		font-size: 0.6875rem;
		background: var(--color-surface-tertiary);
		color: var(--color-text-secondary);
		border-radius: 0.25rem;
		text-transform: capitalize;
		min-height: auto;
		min-width: auto;
	}

	.empty-text {
		font-size: 0.75rem;
		color: var(--color-text-muted);
		font-style: italic;
	}

	.screen-status {
		display: flex;
		gap: 0.25rem;
		margin-top: 0.5rem;
	}

	.status-chip {
		display: inline-flex;
		align-items: center;
		padding: 0.0625rem 0.375rem;
		font-size: 0.625rem;
		font-weight: 600;
		text-transform: uppercase;
		background: rgba(234, 179, 8, 0.15);
		color: #eab308;
		border: 1px solid rgba(234, 179, 8, 0.3);
		border-radius: 9999px;
		min-height: auto;
		min-width: auto;
	}
</style>
