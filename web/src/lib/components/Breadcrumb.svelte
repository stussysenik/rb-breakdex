<!--
  Breadcrumb — navigation trail for hierarchical browse pages.

  Renders a horizontal breadcrumb with separator arrows.
  Each crumb is a tappable link except the last (current page).
-->
<script lang="ts">
	interface Crumb {
		label: string;
		href?: string;
	}

	interface Props {
		crumbs: Crumb[];
	}

	let { crumbs }: Props = $props();
</script>

<nav class="breadcrumb" aria-label="Breadcrumb">
	<ol class="breadcrumb-list">
		{#each crumbs as crumb, i}
			<li class="breadcrumb-item">
				{#if i > 0}
					<span class="breadcrumb-sep" aria-hidden="true">/</span>
				{/if}
				{#if crumb.href && i < crumbs.length - 1}
					<a href={crumb.href} class="breadcrumb-link">{crumb.label}</a>
				{:else}
					<span class="breadcrumb-current" aria-current="page">{crumb.label}</span>
				{/if}
			</li>
		{/each}
	</ol>
</nav>

<style>
	.breadcrumb {
		margin-bottom: 0.75rem;
	}

	.breadcrumb-list {
		display: flex;
		align-items: center;
		flex-wrap: wrap;
		gap: 0.125rem;
		list-style: none;
		padding: 0;
		margin: 0;
	}

	.breadcrumb-item {
		display: flex;
		align-items: center;
		gap: 0.125rem;
		min-height: auto;
	}

	.breadcrumb-sep {
		color: var(--color-text-muted);
		font-size: 0.75rem;
		margin: 0 0.25rem;
	}

	.breadcrumb-link {
		color: var(--color-text-secondary);
		text-decoration: none;
		font-size: 0.8125rem;
		padding: 0.25rem 0.375rem;
		border-radius: 0.25rem;
		transition: color 0.15s ease, background-color 0.15s ease;
		min-height: 2rem;
		display: inline-flex;
		align-items: center;
	}

	.breadcrumb-link:hover {
		color: var(--color-text-primary);
		background-color: var(--color-surface-tertiary);
	}

	.breadcrumb-current {
		color: var(--color-text-muted);
		font-size: 0.8125rem;
		padding: 0.25rem 0;
	}
</style>
