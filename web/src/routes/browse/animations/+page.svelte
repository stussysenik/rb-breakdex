<!--
  Animation Browser — all motion components with timing and spring configs.

  Task 5.8: Timing visualizations, spring configs, curve names,
  and accessibility (respects) flags.
-->
<script lang="ts">
	import { components } from '$lib/data';
	import Breadcrumb from '$lib/components/Breadcrumb.svelte';
	import { shortName, humanize } from '$lib/helpers';
	import type { Component } from '$lib/types';

	const animations = $derived(
		components
			.filter((c) => c.kind === 'animation')
			.sort((a, b) => shortName(a.name).localeCompare(shortName(b.name)))
	);

	const crumbs = [
		{ label: 'Home', href: '/' },
		{ label: 'Browse', href: '/browse' },
		{ label: 'Animations' }
	];

	/** Find the max duration across all animations for bar scaling. */
	const maxDuration = $derived.by(() => {
		let max = 1000;
		for (const anim of animations) {
			if (anim.durations) {
				for (const ms of Object.values(anim.durations)) {
					if (ms > max) max = ms;
				}
			}
		}
		return max;
	});
</script>

<svelte:head>
	<title>Animation Browser - Breakdex</title>
</svelte:head>

<div class="animations-page">
	<Breadcrumb {crumbs} />

	<header class="page-header">
		<h1 class="page-title">Animation Browser</h1>
		<p class="page-subtitle">{animations.length} motion components</p>
	</header>

	{#each animations as anim}
		<section class="anim-section">
			<a
				href="/browse/{encodeURIComponent(anim.cluster ?? 'unclustered')}/{encodeURIComponent(anim.name)}"
				class="anim-header"
			>
				<h2 class="anim-name">{shortName(anim.name)}</h2>
				{#if anim.purpose}
					<p class="anim-purpose">{anim.purpose}</p>
				{/if}
			</a>

			<!-- Durations with visual bars -->
			{#if anim.durations && Object.keys(anim.durations).length > 0}
				<div class="subsection">
					<h3 class="subsection-title">Timing</h3>
					<div class="timing-list">
						{#each Object.entries(anim.durations) as [name, ms]}
							<div class="timing-row">
								<span class="timing-name">{humanize(name)}</span>
								<div class="timing-bar-track">
									<div
										class="timing-bar-fill"
										style:width="{(ms / maxDuration) * 100}%"
									></div>
								</div>
								<code class="timing-ms">{ms}ms</code>
							</div>
						{/each}
					</div>
				</div>
			{/if}

			<!-- Curves -->
			{#if anim.curves && Object.keys(anim.curves).length > 0}
				<div class="subsection">
					<h3 class="subsection-title">Curves</h3>
					<div class="curve-list">
						{#each Object.entries(anim.curves) as [name, curve]}
							<div class="curve-chip">
								<span class="curve-name">{humanize(name)}</span>
								<code class="curve-value">{curve}</code>
							</div>
						{/each}
					</div>
				</div>
			{/if}

			<!-- Springs -->
			{#if anim.springs && Object.keys(anim.springs).length > 0}
				<div class="subsection">
					<h3 class="subsection-title">Springs</h3>
					<div class="spring-grid">
						{#each Object.entries(anim.springs) as [name, config]}
							{@const ratio = config.damping / (2 * Math.sqrt(config.stiffness * config.mass))}
							<div class="spring-card">
								<h4 class="spring-name">{humanize(name)}</h4>
								<div class="spring-params">
									<div class="param">
										<span class="param-label">Mass</span>
										<span class="param-value">{config.mass}</span>
									</div>
									<div class="param">
										<span class="param-label">Stiffness</span>
										<span class="param-value">{config.stiffness}</span>
									</div>
									<div class="param">
										<span class="param-label">Damping</span>
										<span class="param-value">{config.damping}</span>
									</div>
								</div>
								<!-- Visual spring indicator -->
								<div class="spring-visual">
									<div class="spring-indicator" title="Damping ratio visualization">
										<div class="spring-bar-track">
											<div
												class="spring-bar-fill"
												class:underdamped={ratio < 1}
												class:overdamped={ratio > 1}
												class:critical={ratio >= 0.9 && ratio <= 1.1}
												style:width="{Math.min(ratio * 50, 100)}%"
											></div>
										</div>
										<span class="spring-ratio">
											{ratio < 1 ? 'Underdamped' : ratio > 1.1 ? 'Overdamped' : 'Critical'}
											({ratio.toFixed(2)})
										</span>
									</div>
								</div>
							</div>
						{/each}
					</div>
				</div>
			{/if}

			<!-- Respects (accessibility) -->
			{#if anim.respects && anim.respects.length > 0}
				<div class="subsection">
					<h3 class="subsection-title">Accessibility</h3>
					<div class="respect-list">
						{#each anim.respects as flag}
							<span class="respect-badge">{flag.replace(/_/g, ' ')}</span>
						{/each}
					</div>
				</div>
			{/if}
		</section>
	{/each}
</div>

<style>
	.animations-page {
		padding: 1rem 1rem 5rem;
		max-width: 56rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.animations-page {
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

	/* ── Animation section ── */
	.anim-section {
		margin-bottom: 1.5rem;
		padding: 1rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
	}

	.anim-header {
		display: block;
		text-decoration: none;
		color: inherit;
		margin-bottom: 0.75rem;
		min-height: var(--touch-min);
	}

	.anim-header:hover .anim-name {
		color: var(--color-accent-hover);
	}

	.anim-name {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 1rem;
		font-weight: 800;
		color: var(--color-text-primary);
		transition: color 0.15s ease;
	}

	.anim-purpose {
		font-size: 0.8125rem;
		color: var(--color-text-muted);
		margin-top: 0.25rem;
		line-height: 1.4;
	}

	/* ── Subsections ── */
	.subsection {
		margin-bottom: 0.875rem;
	}

	.subsection-title {
		font-size: 0.6875rem;
		font-weight: 700;
		text-transform: uppercase;
		letter-spacing: 0.06em;
		color: var(--color-text-muted);
		margin-bottom: 0.375rem;
	}

	/* ── Timing bars ── */
	.timing-list {
		display: flex;
		flex-direction: column;
		gap: 0.375rem;
	}

	.timing-row {
		display: flex;
		align-items: center;
		gap: 0.5rem;
	}

	.timing-name {
		font-size: 0.8125rem;
		font-weight: 500;
		color: var(--color-text-secondary);
		min-width: 5rem;
		flex-shrink: 0;
	}

	@media (min-width: 640px) {
		.timing-name {
			min-width: 7rem;
		}
	}

	.timing-bar-track {
		flex: 1;
		height: 0.5rem;
		background: var(--color-surface-tertiary);
		border-radius: 9999px;
		overflow: hidden;
	}

	.timing-bar-fill {
		height: 100%;
		background: linear-gradient(90deg, var(--color-accent), var(--color-accent-hover));
		border-radius: 9999px;
		transition: width 0.4s ease-out;
	}

	.timing-ms {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.75rem;
		color: var(--color-text-muted);
		font-variant-numeric: tabular-nums;
		min-width: 3rem;
		text-align: right;
		flex-shrink: 0;
	}

	/* ── Curves ── */
	.curve-list {
		display: flex;
		flex-wrap: wrap;
		gap: 0.375rem;
	}

	.curve-chip {
		display: inline-flex;
		align-items: center;
		gap: 0.375rem;
		padding: 0.25rem 0.625rem;
		background: var(--color-surface-primary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.375rem;
	}

	.curve-name {
		font-size: 0.75rem;
		font-weight: 600;
		color: var(--color-text-secondary);
	}

	.curve-value {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.6875rem;
		color: var(--color-accent-hover);
	}

	/* ── Springs ── */
	.spring-grid {
		display: grid;
		grid-template-columns: 1fr;
		gap: 0.5rem;
	}

	@media (min-width: 640px) {
		.spring-grid {
			grid-template-columns: repeat(2, 1fr);
		}
	}

	.spring-card {
		padding: 0.75rem;
		background: var(--color-surface-primary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
	}

	.spring-name {
		font-size: 0.8125rem;
		font-weight: 700;
		color: var(--color-text-primary);
		margin-bottom: 0.5rem;
	}

	.spring-params {
		display: grid;
		grid-template-columns: repeat(3, 1fr);
		gap: 0.375rem;
		margin-bottom: 0.5rem;
	}

	.param {
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 0.0625rem;
	}

	.param-label {
		font-size: 0.5625rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		color: var(--color-text-muted);
	}

	.param-value {
		font-size: 1rem;
		font-weight: 800;
		color: var(--color-accent);
		font-variant-numeric: tabular-nums;
	}

	/* ── Spring visual ── */
	.spring-visual {
		margin-top: 0.25rem;
	}

	.spring-indicator {
		display: flex;
		flex-direction: column;
		gap: 0.25rem;
	}

	.spring-bar-track {
		height: 0.375rem;
		background: var(--color-surface-tertiary);
		border-radius: 9999px;
		overflow: hidden;
	}

	.spring-bar-fill {
		height: 100%;
		border-radius: 9999px;
		background: var(--color-accent);
	}

	.spring-bar-fill.underdamped {
		background: #fb923c;
	}

	.spring-bar-fill.overdamped {
		background: #60a5fa;
	}

	.spring-bar-fill.critical {
		background: #4ade80;
	}

	.spring-ratio {
		font-size: 0.625rem;
		color: var(--color-text-muted);
	}

	/* ── Respect badges ── */
	.respect-list {
		display: flex;
		flex-wrap: wrap;
		gap: 0.375rem;
	}

	.respect-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.1875rem 0.625rem;
		font-size: 0.75rem;
		font-weight: 500;
		background: rgba(34, 197, 94, 0.12);
		color: #4ade80;
		border: 1px solid rgba(34, 197, 94, 0.25);
		border-radius: 0.375rem;
		text-transform: capitalize;
		min-height: auto;
		min-width: auto;
	}
</style>
