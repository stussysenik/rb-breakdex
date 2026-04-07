<!--
  ColorSwatch — renders a small color preview square with its value.

  Used in token browsers to visualize color values alongside their
  hex/rgb/hsl strings.
-->
<script lang="ts">
	interface Props {
		color: string;
		label?: string;
	}

	let { color, label = '' }: Props = $props();
</script>

<div class="swatch-container">
	<div class="swatch-preview" style:background-color={color}></div>
	<div class="swatch-info">
		{#if label}
			<span class="swatch-label">{label}</span>
		{/if}
		<code class="swatch-value">{color}</code>
	</div>
</div>

<style>
	.swatch-container {
		display: flex;
		align-items: center;
		gap: 0.5rem;
	}

	.swatch-preview {
		width: 1.5rem;
		height: 1.5rem;
		border-radius: 0.25rem;
		border: 1px solid var(--color-border-default);
		flex-shrink: 0;
	}

	.swatch-info {
		display: flex;
		flex-direction: column;
		gap: 0.0625rem;
		min-width: 0;
	}

	.swatch-label {
		font-size: 0.75rem;
		font-weight: 500;
		color: var(--color-text-primary);
	}

	.swatch-value {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.6875rem;
		color: var(--color-text-muted);
	}
</style>
