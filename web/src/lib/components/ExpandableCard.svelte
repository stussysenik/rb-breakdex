<!--
  ExpandableCard — a collapsible card with a header and body.

  Used for Q&A pairs, state descriptions, and other content
  that benefits from progressive disclosure on mobile.
-->
<script lang="ts">
	import type { Snippet } from 'svelte';

	interface Props {
		title: string;
		children: Snippet;
		defaultOpen?: boolean;
	}

	let { title, children, defaultOpen = false }: Props = $props();

	// eslint-disable-next-line svelte/state_referenced_locally -- intentional: default is a one-time initial value
	let open = $state(defaultOpen);
</script>

<div class="expandable-card" class:expanded={open}>
	<button
		class="expandable-header"
		onclick={() => (open = !open)}
		aria-expanded={open}
	>
		<span class="expandable-title">{title}</span>
		<span class="expandable-chevron" aria-hidden="true">{open ? '\u25B2' : '\u25BC'}</span>
	</button>
	{#if open}
		<div class="expandable-body">
			{@render children()}
		</div>
	{/if}
</div>

<style>
	.expandable-card {
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		overflow: hidden;
		transition: border-color 0.15s ease;
	}

	.expandable-card.expanded {
		border-color: var(--color-border-hover);
	}

	.expandable-header {
		display: flex;
		align-items: center;
		justify-content: space-between;
		width: 100%;
		padding: 0.75rem 1rem;
		background: var(--color-surface-secondary);
		border: none;
		cursor: pointer;
		text-align: left;
		color: var(--color-text-primary);
		font-size: 0.875rem;
		font-weight: 500;
		transition: background-color 0.15s ease;
		min-height: var(--touch-min);
	}

	.expandable-header:hover {
		background: var(--color-surface-tertiary);
	}

	.expandable-title {
		flex: 1;
		min-width: 0;
	}

	.expandable-chevron {
		font-size: 0.625rem;
		color: var(--color-text-muted);
		flex-shrink: 0;
		margin-left: 0.5rem;
	}

	.expandable-body {
		padding: 0.75rem 1rem;
		background: var(--color-surface-primary);
		font-size: 0.8125rem;
		color: var(--color-text-secondary);
		line-height: 1.6;
	}
</style>
