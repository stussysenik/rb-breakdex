<!--
  Token Browser — grid of all design tokens with color swatches.

  Task 5.8: Shows token name-value pairs, color swatches for hex values,
  mode variations, and scale definitions.
-->
<script lang="ts">
	import { components } from '$lib/data';
	import Breadcrumb from '$lib/components/Breadcrumb.svelte';
	import ColorSwatch from '$lib/components/ColorSwatch.svelte';
	import { shortName, humanize, isColorValue } from '$lib/helpers';
	import type { Component } from '$lib/types';

	const tokens = $derived(
		components
			.filter((c) => c.kind === 'token')
			.sort((a, b) => shortName(a.name).localeCompare(shortName(b.name)))
	);

	const crumbs = [
		{ label: 'Home', href: '/' },
		{ label: 'Browse', href: '/browse' },
		{ label: 'Tokens' }
	];

	function formatValue(val: unknown): string {
		if (typeof val === 'string') return val;
		if (typeof val === 'number' || typeof val === 'boolean') return String(val);
		return JSON.stringify(val, null, 2);
	}
</script>

<svelte:head>
	<title>Token Browser - Breakdex</title>
</svelte:head>

<div class="tokens-page">
	<Breadcrumb {crumbs} />

	<header class="page-header">
		<h1 class="page-title">Token Browser</h1>
		<p class="page-subtitle">{tokens.length} design tokens</p>
	</header>

	{#each tokens as token}
		<section class="token-section">
			<a
				href="/browse/{encodeURIComponent(token.cluster ?? 'unclustered')}/{encodeURIComponent(token.name)}"
				class="token-section-header"
			>
				<h2 class="token-name">{shortName(token.name)}</h2>
				{#if token.purpose}
					<p class="token-purpose">{token.purpose}</p>
				{/if}
			</a>

			<!-- Direct values -->
			{#if token.values && Object.keys(token.values).length > 0}
				<div class="subsection">
					<h3 class="subsection-title">Values</h3>
					<div class="value-grid">
						{#each Object.entries(token.values) as [key, val]}
							<div class="value-cell">
								{#if typeof val === 'string' && isColorValue(val)}
									<ColorSwatch color={val} label={key} />
								{:else}
									<span class="val-key">{key}</span>
									<code class="val-value">{formatValue(val)}</code>
								{/if}
							</div>
						{/each}
					</div>
				</div>
			{/if}

			<!-- Modes -->
			{#if token.modes && Object.keys(token.modes).length > 0}
				<div class="subsection">
					<h3 class="subsection-title">Modes</h3>
					<div class="modes-grid">
						{#each Object.entries(token.modes) as [mode, modeTokens]}
							<div class="mode-card">
								<h4 class="mode-name">{humanize(mode)}</h4>
								<div class="mode-values">
									{#each Object.entries(modeTokens) as [key, val]}
										<div class="mode-value-item">
											{#if isColorValue(val)}
												<div class="mode-swatch" style:background-color={val}></div>
											{/if}
											<span class="mode-key">{key}</span>
											<code class="mode-val">{val}</code>
										</div>
									{/each}
								</div>
							</div>
						{/each}
					</div>
				</div>
			{/if}

			<!-- Scale -->
			{#if token.scale && Object.keys(token.scale).length > 0}
				<div class="subsection">
					<h3 class="subsection-title">Scale</h3>
					<div class="scale-grid">
						{#each Object.entries(token.scale) as [key, val]}
							<div class="scale-cell">
								<span class="scale-key">{key}</span>
								<code class="scale-val">{formatValue(val)}</code>
							</div>
						{/each}
					</div>
				</div>
			{/if}
		</section>
	{/each}
</div>

<style>
	.tokens-page {
		padding: 1rem 1rem 5rem;
		max-width: 56rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.tokens-page {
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

	/* ── Token section ── */
	.token-section {
		margin-bottom: 2rem;
		padding: 1rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
	}

	.token-section-header {
		display: block;
		text-decoration: none;
		color: inherit;
		margin-bottom: 1rem;
		min-height: var(--touch-min);
	}

	.token-section-header:hover .token-name {
		color: var(--color-accent-hover);
	}

	.token-name {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 1.125rem;
		font-weight: 800;
		color: var(--color-text-primary);
		transition: color 0.15s ease;
	}

	.token-purpose {
		font-size: 0.8125rem;
		color: var(--color-text-muted);
		margin-top: 0.25rem;
		line-height: 1.4;
	}

	/* ── Subsections ── */
	.subsection {
		margin-bottom: 1rem;
	}

	.subsection-title {
		font-size: 0.6875rem;
		font-weight: 700;
		text-transform: uppercase;
		letter-spacing: 0.06em;
		color: var(--color-text-muted);
		margin-bottom: 0.5rem;
	}

	/* ── Value grid ── */
	.value-grid {
		display: grid;
		grid-template-columns: repeat(2, 1fr);
		gap: 0.5rem;
	}

	@media (min-width: 640px) {
		.value-grid {
			grid-template-columns: repeat(3, 1fr);
		}
	}

	@media (min-width: 1024px) {
		.value-grid {
			grid-template-columns: repeat(4, 1fr);
		}
	}

	.value-cell {
		padding: 0.5rem;
		background: var(--color-surface-primary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.375rem;
	}

	.val-key {
		display: block;
		font-size: 0.75rem;
		font-weight: 600;
		color: var(--color-text-secondary);
		margin-bottom: 0.125rem;
	}

	.val-value {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.6875rem;
		color: var(--color-text-muted);
		word-break: break-all;
	}

	/* ── Modes grid ── */
	.modes-grid {
		display: grid;
		grid-template-columns: 1fr;
		gap: 0.75rem;
	}

	@media (min-width: 640px) {
		.modes-grid {
			grid-template-columns: repeat(2, 1fr);
		}
	}

	.mode-card {
		padding: 0.75rem;
		background: var(--color-surface-primary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
	}

	.mode-name {
		font-size: 0.8125rem;
		font-weight: 700;
		color: var(--color-text-primary);
		margin-bottom: 0.5rem;
	}

	.mode-values {
		display: flex;
		flex-direction: column;
		gap: 0.25rem;
	}

	.mode-value-item {
		display: flex;
		align-items: center;
		gap: 0.5rem;
	}

	.mode-swatch {
		width: 1.125rem;
		height: 1.125rem;
		border-radius: 0.1875rem;
		border: 1px solid var(--color-border-default);
		flex-shrink: 0;
	}

	.mode-key {
		font-size: 0.75rem;
		font-weight: 500;
		color: var(--color-text-secondary);
		min-width: 4rem;
	}

	.mode-val {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.6875rem;
		color: var(--color-text-muted);
	}

	/* ── Scale grid ── */
	.scale-grid {
		display: grid;
		grid-template-columns: repeat(2, 1fr);
		gap: 0.375rem;
	}

	@media (min-width: 640px) {
		.scale-grid {
			grid-template-columns: repeat(3, 1fr);
		}
	}

	.scale-cell {
		display: flex;
		justify-content: space-between;
		align-items: center;
		padding: 0.375rem 0.625rem;
		background: var(--color-surface-primary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.375rem;
	}

	.scale-key {
		font-size: 0.75rem;
		font-weight: 600;
		color: var(--color-text-secondary);
	}

	.scale-val {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.75rem;
		color: var(--color-accent);
		font-weight: 700;
	}
</style>
