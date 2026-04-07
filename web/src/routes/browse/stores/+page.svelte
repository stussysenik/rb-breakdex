<!--
  Store Inspector — all tables grouped by concern pattern.

  Task 5.6: Shows columns, foreign key arrows, and which components
  read/write each table. Tables grouped by concern (SyncAware,
  ContentAddressed, Polymorphic, Archivable, Unconcerned).
-->
<script lang="ts">
	import { components } from '$lib/data';
	import Breadcrumb from '$lib/components/Breadcrumb.svelte';
	import ComponentLink from '$lib/components/ComponentLink.svelte';
	import { shortName, humanize, getComponentUrl } from '$lib/helpers';
	import type { Component } from '$lib/types';

	/** All table components. */
	const tables = $derived(
		components
			.filter((c) => c.kind === 'table')
			.sort((a, b) => shortName(a.name).localeCompare(shortName(b.name)))
	);

	/** Group tables by concern pattern. */
	const groupedByConcern = $derived.by(() => {
		const groups = new Map<string, Component[]>();

		for (const table of tables) {
			if (table.concerns && table.concerns.length > 0) {
				for (const concern of table.concerns) {
					const existing = groups.get(concern) ?? [];
					existing.push(table);
					groups.set(concern, existing);
				}
			} else {
				const existing = groups.get('Unconcerned') ?? [];
				existing.push(table);
				groups.set('Unconcerned', existing);
			}
		}

		// Sort: named concerns first, "Unconcerned" last
		return [...groups.entries()].sort((a, b) => {
			if (a[0] === 'Unconcerned') return 1;
			if (b[0] === 'Unconcerned') return -1;
			return a[0].localeCompare(b[0]);
		});
	});

	/** Find all components that read from a given table. */
	function readersOf(tableName: string): string[] {
		const short = shortName(tableName).toLowerCase();
		const readers: string[] = [];
		for (const c of components) {
			if (c.kind === 'table') continue;
			const reads = [...(c.readsFrom ?? []), ...(c.reads ?? [])];
			if (reads.some((r) => r.toLowerCase() === short || r === tableName)) {
				readers.push(c.name);
			}
		}
		return [...new Set(readers)];
	}

	/** Find all components that write to a given table. */
	function writersOf(tableName: string): string[] {
		const short = shortName(tableName).toLowerCase();
		const writers: string[] = [];
		for (const c of components) {
			if (c.kind === 'table') continue;
			const writes = [...(c.writesTo ?? []), ...(c.writes ?? [])];
			if (writes.some((w) => w.toLowerCase() === short || w === tableName)) {
				writers.push(c.name);
			}
		}
		return [...new Set(writers)];
	}

	const crumbs = [
		{ label: 'Home', href: '/' },
		{ label: 'Browse', href: '/browse' },
		{ label: 'Stores' }
	];
</script>

<svelte:head>
	<title>Store Inspector - Breakdex</title>
</svelte:head>

<div class="stores-page">
	<Breadcrumb {crumbs} />

	<header class="page-header">
		<h1 class="page-title">Store Inspector</h1>
		<p class="page-subtitle">{tables.length} tables in the data layer</p>
	</header>

	{#each groupedByConcern as [concern, group]}
		<section class="concern-group">
			<div class="concern-header">
				<h2 class="concern-name">{concern}</h2>
				<span class="concern-count">{group.length}</span>
			</div>

			{#each group as table}
				{@const readers = readersOf(shortName(table.name))}
				{@const writers = writersOf(shortName(table.name))}
				<div class="table-card">
					<div class="table-header">
						<a
							href="/browse/{encodeURIComponent(table.cluster ?? 'unclustered')}/{encodeURIComponent(table.name)}"
							class="table-name-link"
						>
							{shortName(table.name)}
						</a>
						{#if table.purpose}
							<span class="table-purpose">{table.purpose}</span>
						{/if}
					</div>

					<!-- Columns preview -->
					{#if table.columns && table.columns.length > 0}
						<div class="columns-preview">
							{#each table.columns as col}
								<div class="col-chip">
									<span class="col-chip-name">{col.name}</span>
									<span class="col-chip-type">{col.type}</span>
								</div>
							{/each}
						</div>
					{/if}

					<!-- Foreign keys -->
					{#if table.foreignKeys && table.foreignKeys.length > 0}
						<div class="fk-row">
							{#each table.foreignKeys as fk}
								{@const url = getComponentUrl(fk.references) ?? getComponentUrl(`${fk.references}_table`)}
								<span class="fk-chip">
									{fk.column} \u2192
									{#if url}
										<a href={url} class="fk-link">{fk.references}</a>
									{:else}
										{fk.references}
									{/if}
								</span>
							{/each}
						</div>
					{/if}

					<!-- Readers/writers -->
					<div class="access-row">
						{#if readers.length > 0}
							<div class="access-group">
								<span class="access-label">Read by:</span>
								{#each readers.slice(0, 5) as r}
									<ComponentLink name={r} />
								{/each}
								{#if readers.length > 5}
									<span class="access-more">+{readers.length - 5} more</span>
								{/if}
							</div>
						{/if}
						{#if writers.length > 0}
							<div class="access-group">
								<span class="access-label">Written by:</span>
								{#each writers.slice(0, 5) as w}
									<ComponentLink name={w} />
								{/each}
								{#if writers.length > 5}
									<span class="access-more">+{writers.length - 5} more</span>
								{/if}
							</div>
						{/if}
					</div>
				</div>
			{/each}
		</section>
	{/each}
</div>

<style>
	.stores-page {
		padding: 1rem 1rem 5rem;
		max-width: 56rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.stores-page {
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

	/* ── Concern groups ── */
	.concern-group {
		margin-bottom: 2rem;
	}

	.concern-header {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		margin-bottom: 0.625rem;
		padding-bottom: 0.375rem;
		border-bottom: 1px solid var(--color-border-default);
	}

	.concern-name {
		font-size: 0.875rem;
		font-weight: 700;
		color: var(--color-accent-hover);
	}

	.concern-count {
		font-size: 0.6875rem;
		font-weight: 700;
		padding: 0.0625rem 0.375rem;
		background: var(--color-surface-tertiary);
		color: var(--color-text-muted);
		border-radius: 9999px;
	}

	/* ── Table card ── */
	.table-card {
		padding: 0.875rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		margin-bottom: 0.5rem;
	}

	.table-header {
		display: flex;
		flex-direction: column;
		gap: 0.125rem;
		margin-bottom: 0.5rem;
	}

	.table-name-link {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.875rem;
		font-weight: 700;
		color: var(--color-text-primary);
		text-decoration: none;
		min-height: var(--touch-min);
		display: inline-flex;
		align-items: center;
	}

	.table-name-link:hover {
		color: var(--color-accent-hover);
	}

	.table-purpose {
		font-size: 0.75rem;
		color: var(--color-text-muted);
		line-height: 1.4;
	}

	/* ── Columns preview ── */
	.columns-preview {
		display: flex;
		flex-wrap: wrap;
		gap: 0.25rem;
		margin-bottom: 0.5rem;
	}

	.col-chip {
		display: inline-flex;
		align-items: center;
		gap: 0.25rem;
		padding: 0.125rem 0.375rem;
		background: var(--color-surface-tertiary);
		border-radius: 0.25rem;
		font-size: 0.6875rem;
	}

	.col-chip-name {
		font-weight: 600;
		color: var(--color-text-secondary);
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
	}

	.col-chip-type {
		color: var(--color-text-muted);
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
	}

	/* ── Foreign keys ── */
	.fk-row {
		display: flex;
		flex-wrap: wrap;
		gap: 0.375rem;
		margin-bottom: 0.5rem;
	}

	.fk-chip {
		display: inline-flex;
		align-items: center;
		gap: 0.25rem;
		padding: 0.125rem 0.5rem;
		font-size: 0.6875rem;
		background: rgba(59, 130, 246, 0.1);
		color: var(--color-text-secondary);
		border: 1px solid rgba(59, 130, 246, 0.2);
		border-radius: 0.375rem;
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		min-height: auto;
		min-width: auto;
	}

	.fk-link {
		color: var(--color-accent-hover);
		text-decoration: none;
		min-height: auto;
		min-width: auto;
	}

	.fk-link:hover {
		text-decoration: underline;
	}

	/* ── Access rows ── */
	.access-row {
		display: flex;
		flex-direction: column;
		gap: 0.375rem;
	}

	.access-group {
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		gap: 0.25rem;
	}

	.access-label {
		font-size: 0.6875rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.04em;
		color: var(--color-text-muted);
		margin-right: 0.125rem;
	}

	.access-more {
		font-size: 0.6875rem;
		color: var(--color-text-muted);
		font-style: italic;
	}
</style>
