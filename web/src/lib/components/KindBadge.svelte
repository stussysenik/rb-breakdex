<!--
  KindBadge — displays a component kind as a styled pill badge.

  Used throughout the browse UI to visually distinguish features,
  services, tables, screens, tokens, animations, plugins, themes, and systems.
-->
<script lang="ts">
	import type { ComponentKind } from '$lib/types';
	import { kindColor } from '$lib/helpers';

	interface Props {
		kind: ComponentKind;
		size?: 'sm' | 'md';
	}

	let { kind, size = 'sm' }: Props = $props();

	const colors = $derived(kindColor(kind));
</script>

<span
	class="kind-badge"
	class:kind-badge-md={size === 'md'}
	style:background-color={colors.bg}
	style:color={colors.text}
	style:border-color={colors.border}
>
	{kind}
</span>

<style>
	.kind-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.125rem 0.5rem;
		font-size: 0.6875rem;
		font-weight: 600;
		text-transform: capitalize;
		border-radius: 9999px;
		border: 1px solid;
		white-space: nowrap;
		line-height: 1.4;
		min-height: auto;
		min-width: auto;
	}

	.kind-badge-md {
		padding: 0.25rem 0.625rem;
		font-size: 0.75rem;
	}
</style>
