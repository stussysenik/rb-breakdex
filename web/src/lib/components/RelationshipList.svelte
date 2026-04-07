<!--
  RelationshipList — renders a labeled section of component references.

  Shows a section header with an edge-type label and a list of
  ComponentLink items. Used on the component detail page for
  depends_on, reads_from, writes_to, renders_with, etc.
-->
<script lang="ts">
	import ComponentLink from './ComponentLink.svelte';

	interface Props {
		/** Section label (e.g. "Depends On", "Reads From"). */
		label: string;
		/** Array of component reference names. */
		items: string[];
		/** Optional icon/emoji for the section. */
		icon?: string;
	}

	let { label, items, icon = '' }: Props = $props();
</script>

{#if items.length > 0}
	<div class="relationship-section">
		<h4 class="relationship-label">
			{#if icon}<span class="relationship-icon">{icon}</span>{/if}
			{label}
			<span class="relationship-count">{items.length}</span>
		</h4>
		<div class="relationship-items">
			{#each items as item}
				<ComponentLink name={item} />
			{/each}
		</div>
	</div>
{/if}

<style>
	.relationship-section {
		padding: 0.75rem 0;
	}

	.relationship-label {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		font-size: 0.75rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		color: var(--color-text-muted);
		margin-bottom: 0.5rem;
	}

	.relationship-icon {
		font-size: 0.875rem;
	}

	.relationship-count {
		display: inline-flex;
		align-items: center;
		justify-content: center;
		min-width: 1.25rem;
		height: 1.25rem;
		padding: 0 0.375rem;
		font-size: 0.625rem;
		font-weight: 700;
		border-radius: 9999px;
		background: var(--color-surface-tertiary);
		color: var(--color-text-secondary);
	}

	.relationship-items {
		display: flex;
		flex-wrap: wrap;
		gap: 0.375rem;
	}
</style>
