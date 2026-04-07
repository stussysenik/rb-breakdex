<!--
  ComponentLink — renders a component reference as a tappable link.

  If the referenced name resolves to a known component, renders an <a> tag
  linking to its detail page. Otherwise renders plain text.

  Used in relationship lists (depends_on, reads_from, etc.) to enable
  cross-reference navigation throughout the architecture browser.
-->
<script lang="ts">
	import { getComponentUrl, shortName } from '$lib/helpers';

	interface Props {
		/** The component reference name (full or short). */
		name: string;
		/** Whether to show the short display name instead of the full reference. */
		showShort?: boolean;
	}

	let { name, showShort = true }: Props = $props();

	const url = $derived(getComponentUrl(name));
	const displayName = $derived(showShort ? shortName(name) : name);
</script>

{#if url}
	<a href={url} class="component-link">{displayName}</a>
{:else}
	<span class="component-ref">{name}</span>
{/if}

<style>
	.component-link {
		color: var(--color-accent-hover);
		text-decoration: none;
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.8125rem;
		padding: 0.125rem 0.375rem;
		border-radius: 0.25rem;
		background: rgba(99, 102, 241, 0.08);
		transition: background-color 0.15s ease, color 0.15s ease;
		min-height: auto;
		min-width: auto;
		display: inline;
		line-height: 1.6;
	}

	.component-link:hover {
		background: rgba(99, 102, 241, 0.18);
		color: #a5b4fc;
	}

	.component-ref {
		color: var(--color-text-muted);
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.8125rem;
		min-height: auto;
		min-width: auto;
	}
</style>
