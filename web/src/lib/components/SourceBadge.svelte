<!--
  SourceBadge — displays a source file location in a monospace pill.

  Shows "file:line" format with copy-to-clipboard on tap.
  Used on component detail pages when sourceLocation is available.
-->
<script lang="ts">
	import type { SourceLocation } from '$lib/types';

	interface Props {
		source: SourceLocation;
	}

	let { source }: Props = $props();

	let copied = $state(false);

	const displayText = $derived(`${source.file}:${source.lineStart}`);

	async function copyToClipboard() {
		try {
			await navigator.clipboard.writeText(displayText);
			copied = true;
			setTimeout(() => (copied = false), 2000);
		} catch {
			// Clipboard API may not be available in all contexts
		}
	}
</script>

<button class="source-badge" onclick={copyToClipboard} title="Copy source location">
	<span class="source-icon" aria-hidden="true">{copied ? '\u2713' : '\u2398'}</span>
	<code class="source-text">{displayText}</code>
</button>

<style>
	.source-badge {
		display: inline-flex;
		align-items: center;
		gap: 0.375rem;
		padding: 0.25rem 0.625rem;
		background: var(--color-surface-tertiary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.375rem;
		cursor: pointer;
		transition: background-color 0.15s ease, border-color 0.15s ease;
		min-height: var(--touch-min);
	}

	.source-badge:hover {
		background: var(--color-surface-elevated);
		border-color: var(--color-border-hover);
	}

	.source-icon {
		font-size: 0.75rem;
		color: var(--color-text-muted);
	}

	.source-text {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.75rem;
		color: var(--color-text-secondary);
	}
</style>
