<!--
  Component Detail — full view of a single architecture component.

  Tasks 5.1 (detail page), 5.2 (semantic data), 5.3 (type-specific sections),
  5.4 (cross-reference nav), 5.5 (source badge).

  Renders identity, relationships, semantics, and type-specific data
  (table columns, token values, screen interactions, animation timings).
-->
<script lang="ts">
	import { page } from '$app/state';
	import { components } from '$lib/data';
	import KindBadge from '$lib/components/KindBadge.svelte';
	import Breadcrumb from '$lib/components/Breadcrumb.svelte';
	import ComponentLink from '$lib/components/ComponentLink.svelte';
	import RelationshipList from '$lib/components/RelationshipList.svelte';
	import ExpandableCard from '$lib/components/ExpandableCard.svelte';
	import SourceBadge from '$lib/components/SourceBadge.svelte';
	import ColorSwatch from '$lib/components/ColorSwatch.svelte';
	import {
		findComponent,
		shortName,
		humanize,
		isColorValue,
		getComponentUrl,
		clusterColor
	} from '$lib/helpers';
	import type { Component } from '$lib/types';

	const cluster = $derived(decodeURIComponent(page.params.cluster));
	const componentName = $derived(decodeURIComponent(page.params.component));
	const color = $derived(clusterColor(cluster));

	/** The component data object. */
	const comp = $derived(findComponent(cluster, componentName));

	const crumbs = $derived([
		{ label: 'Home', href: '/' },
		{ label: 'Browse', href: '/browse' },
		{ label: humanize(cluster), href: `/browse/${encodeURIComponent(cluster)}` },
		{ label: comp ? shortName(comp.name) : componentName }
	]);

	/** Relationship edge definitions — only shown when the component has data. */
	const relationships = $derived.by(() => {
		if (!comp) return [];
		return [
			{ label: 'Depends On', items: comp.dependsOn ?? [], icon: '\u2192' },
			{ label: 'Reads From', items: comp.readsFrom ?? [], icon: '\u2190' },
			{ label: 'Writes To', items: comp.writesTo ?? [], icon: '\u2192' },
			{ label: 'Renders With', items: comp.rendersWith ?? [], icon: '\u25A3' },
			{ label: 'Edited By', items: comp.editedBy ?? [], icon: '\u270E' },
			{ label: 'Configured By', items: comp.configuredBy ?? [], icon: '\u2699' },
			{ label: 'Touches', items: comp.touches ?? [], icon: '\u2022' },
			{ label: 'Breaks If', items: comp.breaksIf ?? [], icon: '\u26A0' },
			{ label: 'Validated By', items: comp.validatedBy ?? [], icon: '\u2713' }
		].filter((r) => r.items.length > 0);
	});

	/** Check if a foreign key references a known component/table. */
	function fkUrl(references: string): string | null {
		// Try direct name, then with table suffix pattern
		return getComponentUrl(references) ?? getComponentUrl(`${references}_table`);
	}

	/** Format a JSON value for display (stringify objects, pass strings through). */
	function formatValue(value: unknown): string {
		if (typeof value === 'string') return value;
		if (typeof value === 'number' || typeof value === 'boolean') return String(value);
		return JSON.stringify(value, null, 2);
	}
</script>

<svelte:head>
	<title>{comp ? shortName(comp.name) : componentName} - Breakdex</title>
</svelte:head>

<div class="detail-page">
	<Breadcrumb {crumbs} />

	{#if comp}
		<!-- ── Identity header ── -->
		<header class="comp-header">
			<div class="header-row">
				<h1 class="comp-title">{shortName(comp.name)}</h1>
				<KindBadge kind={comp.kind} size="md" />
			</div>
			<p class="comp-full-name">{comp.name}</p>
			{#if comp.purpose}
				<p class="comp-purpose">{comp.purpose}</p>
			{/if}
			{#if comp.semantics}
				<p class="comp-semantics">{comp.semantics}</p>
			{/if}

			<div class="header-meta">
				{#if comp.sourceLocation}
					<SourceBadge source={comp.sourceLocation} />
				{/if}
				{#if comp.status && comp.status.length > 0}
					{#each comp.status as s}
						<span class="status-badge">{s}</span>
					{/each}
				{/if}
			</div>
		</header>

		<!-- ── Relationship edges ── -->
		{#if relationships.length > 0}
			<section class="section">
				<h2 class="section-title">Relationships</h2>
				<div class="relationships-grid">
					{#each relationships as rel}
						<RelationshipList label={rel.label} items={rel.items} icon={rel.icon} />
					{/each}
				</div>
			</section>
		{/if}

		<!-- ── Owns / Reads / Writes summary ── -->
		{#if comp.owns.length > 0 || comp.reads.length > 0 || comp.writes.length > 0}
			<section class="section">
				<h2 class="section-title">Data Access</h2>
				<div class="relationships-grid">
					{#if comp.owns.length > 0}
						<RelationshipList label="Owns" items={comp.owns} icon="\u2605" />
					{/if}
					{#if comp.reads.length > 0}
						<RelationshipList label="Reads" items={comp.reads} icon="\u2190" />
					{/if}
					{#if comp.writes.length > 0}
						<RelationshipList label="Writes" items={comp.writes} icon="\u2192" />
					{/if}
				</div>
			</section>
		{/if}

		<!-- ── Routes ── -->
		{#if comp.routes && comp.routes.length > 0}
			<section class="section">
				<h2 class="section-title">Routes</h2>
				<div class="route-list">
					{#each comp.routes as route}
						<code class="route-item">{route}</code>
					{/each}
				</div>
			</section>
		{/if}

		<!-- ── Task 5.2: Semantic data rendering ── -->

		<!-- Answers: Q&A pairs -->
		{#if comp.answers && Object.keys(comp.answers).length > 0}
			<section class="section">
				<h2 class="section-title">Answers</h2>
				<div class="answers-list">
					{#each Object.entries(comp.answers) as [question, answer]}
						<ExpandableCard title={question}>
							{#if typeof answer === 'string'}
								<p>{answer}</p>
							{:else if Array.isArray(answer)}
								<ul class="answer-list">
									{#each answer as item}
										<li>
											{#if typeof item === 'string'}
												{@const url = getComponentUrl(item)}
												{#if url}
													<a href={url} class="inline-link">{item}</a>
												{:else}
													{item}
												{/if}
											{:else}
												<pre class="answer-json">{JSON.stringify(item, null, 2)}</pre>
											{/if}
										</li>
									{/each}
								</ul>
							{:else}
								<div class="answer-object">
									{#each Object.entries(answer as Record<string, unknown>) as [key, val]}
										<div class="answer-kv">
											<span class="answer-key">{key}:</span>
											{#if typeof val === 'string'}
												{@const url = getComponentUrl(val)}
												{#if url}
													<a href={url} class="inline-link">{val}</a>
												{:else}
													<span class="answer-val">{val}</span>
												{/if}
											{:else if Array.isArray(val)}
												<span class="answer-val">
													{#each val as v, i}
														{@const vUrl = getComponentUrl(String(v))}
														{#if vUrl}
															<a href={vUrl} class="inline-link">{v}</a>
														{:else}
															{v}
														{/if}
														{#if i < val.length - 1}, {/if}
													{/each}
												</span>
											{:else}
												<span class="answer-val">{formatValue(val)}</span>
											{/if}
										</div>
									{/each}
								</div>
							{/if}
						</ExpandableCard>
					{/each}
				</div>
			</section>
		{/if}

		<!-- States: condition → behavior mapping -->
		{#if comp.states && Object.keys(comp.states).length > 0}
			<section class="section">
				<h2 class="section-title">States</h2>
				<div class="states-table-wrapper">
					<table class="data-table">
						<thead>
							<tr>
								<th>State</th>
								<th>Behavior</th>
							</tr>
						</thead>
						<tbody>
							{#each Object.entries(comp.states) as [state, behavior]}
								<tr>
									<td class="state-name">{humanize(state)}</td>
									<td>
										{#if typeof behavior === 'string'}
											{behavior}
										{:else}
											<div class="state-props">
												{#each Object.entries(behavior as Record<string, unknown>) as [k, v]}
													<div class="state-kv">
														<span class="state-key">{k}:</span>
														<span class="state-val">{formatValue(v)}</span>
													</div>
												{/each}
											</div>
										{/if}
									</td>
								</tr>
							{/each}
						</tbody>
					</table>
				</div>
			</section>
		{/if}

		<!-- Invariants: rule + enforced_by -->
		{#if comp.invariants && comp.invariants.length > 0}
			<section class="section">
				<h2 class="section-title">Invariants</h2>
				<div class="invariants-list">
					{#each comp.invariants as inv}
						<div class="invariant-card">
							<p class="invariant-rule">{inv.rule}</p>
							{#if inv.enforcedBy}
								<p class="invariant-enforced">
									Enforced by: <ComponentLink name={inv.enforcedBy} />
								</p>
							{/if}
						</div>
					{/each}
				</div>
			</section>
		{/if}

		<!-- Preferences: "prefer X over Y — reason" -->
		{#if comp.preferences && comp.preferences.length > 0}
			<section class="section">
				<h2 class="section-title">Preferences</h2>
				<div class="preferences-list">
					{#each comp.preferences as pref}
						<div class="pref-card">
							<p class="pref-text">
								Prefer <ComponentLink name={pref.use} />
								over <ComponentLink name={pref.over} />
							</p>
							<p class="pref-reason">{pref.reason}</p>
						</div>
					{/each}
				</div>
			</section>
		{/if}

		<!-- ── Task 5.3: Type-specific sections ── -->

		<!-- TABLE: columns, indexes, foreign keys, concerns -->
		{#if comp.kind === 'table'}
			{#if comp.columns && comp.columns.length > 0}
				<section class="section">
					<h2 class="section-title">Columns</h2>
					<div class="states-table-wrapper">
						<table class="data-table">
							<thead>
								<tr>
									<th>Name</th>
									<th>Type</th>
									<th>Constraints</th>
								</tr>
							</thead>
							<tbody>
								{#each comp.columns as col}
									<tr>
										<td class="col-name">{col.name}</td>
										<td class="col-type">{col.type}</td>
										<td class="col-constraints">
											{#if col.notNull}<span class="constraint-badge">NOT NULL</span>{/if}
											{#if col.default != null}<span class="constraint-badge">DEFAULT: {col.default}</span>{/if}
											{#if col.enum}<span class="constraint-badge">ENUM: {col.enum.join(', ')}</span>{/if}
											{#if col.minLength}<span class="constraint-badge">MIN: {col.minLength}</span>{/if}
										</td>
									</tr>
								{/each}
							</tbody>
						</table>
					</div>
				</section>
			{/if}

			{#if comp.primaryKey && comp.primaryKey.length > 0}
				<section class="section">
					<h2 class="section-title">Primary Key</h2>
					<code class="inline-code">{comp.primaryKey.join(', ')}</code>
				</section>
			{/if}

			{#if comp.foreignKeys && comp.foreignKeys.length > 0}
				<section class="section">
					<h2 class="section-title">Foreign Keys</h2>
					<div class="fk-list">
						{#each comp.foreignKeys as fk}
							{@const url = fkUrl(fk.references)}
							<div class="fk-item">
								<code class="fk-col">{fk.column}</code>
								<span class="fk-arrow">\u2192</span>
								{#if url}
									<a href={url} class="fk-ref">{fk.references}</a>
								{:else}
									<code class="fk-ref-plain">{fk.references}</code>
								{/if}
							</div>
						{/each}
					</div>
				</section>
			{/if}

			{#if comp.indexes && comp.indexes.length > 0}
				<section class="section">
					<h2 class="section-title">Indexes</h2>
					<div class="index-list">
						{#each comp.indexes as idx}
							<div class="index-item">
								<span class="index-name">{idx.name}</span>
								<code class="index-cols">({idx.columns.join(', ')})</code>
							</div>
						{/each}
					</div>
				</section>
			{/if}

			{#if comp.triggers && comp.triggers.length > 0}
				<section class="section">
					<h2 class="section-title">Triggers</h2>
					{#each comp.triggers as trigger}
						<div class="trigger-item">
							<span class="trigger-name">{trigger.name}</span>
							<span class="trigger-desc">{trigger.description}</span>
						</div>
					{/each}
				</section>
			{/if}

			{#if comp.concerns && comp.concerns.length > 0}
				<section class="section">
					<h2 class="section-title">Concerns</h2>
					<div class="badge-row">
						{#each comp.concerns as concern}
							<span class="concern-badge">{concern}</span>
						{/each}
					</div>
				</section>
			{/if}
		{/if}

		<!-- TOKEN: values, modes, scale -->
		{#if comp.kind === 'token'}
			{#if comp.values && Object.keys(comp.values).length > 0}
				<section class="section">
					<h2 class="section-title">Values</h2>
					<div class="token-grid">
						{#each Object.entries(comp.values) as [key, val]}
							<div class="token-item">
								{#if typeof val === 'string' && isColorValue(val)}
									<ColorSwatch color={val} label={key} />
								{:else}
									<span class="token-key">{key}</span>
									<code class="token-val">{formatValue(val)}</code>
								{/if}
							</div>
						{/each}
					</div>
				</section>
			{/if}

			{#if comp.modes && Object.keys(comp.modes).length > 0}
				<section class="section">
					<h2 class="section-title">Modes</h2>
					{#each Object.entries(comp.modes) as [mode, tokens]}
						<div class="mode-group">
							<h3 class="mode-name">{humanize(mode)}</h3>
							<div class="token-grid">
								{#each Object.entries(tokens) as [key, val]}
									<div class="token-item">
										{#if isColorValue(val)}
											<ColorSwatch color={val} label={key} />
										{:else}
											<span class="token-key">{key}</span>
											<code class="token-val">{val}</code>
										{/if}
									</div>
								{/each}
							</div>
						</div>
					{/each}
				</section>
			{/if}

			{#if comp.scale && Object.keys(comp.scale).length > 0}
				<section class="section">
					<h2 class="section-title">Scale</h2>
					<div class="token-grid">
						{#each Object.entries(comp.scale) as [key, val]}
							<div class="token-item">
								<span class="token-key">{key}</span>
								<code class="token-val">{formatValue(val)}</code>
							</div>
						{/each}
					</div>
				</section>
			{/if}
		{/if}

		<!-- SCREEN: tab, routes, view modes, interactions, empty state -->
		{#if comp.kind === 'screen'}
			<section class="section">
				<h2 class="section-title">Screen Info</h2>
				<div class="screen-meta">
					<div class="meta-row">
						<span class="meta-label">Type:</span>
						<span class="meta-value">{comp.modal ? 'Modal' : 'Tab Screen'}</span>
					</div>
					{#if comp.tab}
						<div class="meta-row">
							<span class="meta-label">Tab:</span>
							<span class="meta-value">{comp.tab}</span>
						</div>
					{/if}
				</div>
			</section>

			{#if comp.viewModes && comp.viewModes.length > 0}
				<section class="section">
					<h2 class="section-title">View Modes</h2>
					<div class="badge-row">
						{#each comp.viewModes as mode}
							<span class="view-mode-badge">{mode}</span>
						{/each}
					</div>
				</section>
			{/if}

			{#if comp.interactions && comp.interactions.length > 0}
				<section class="section">
					<h2 class="section-title">Interactions</h2>
					<div class="badge-row">
						{#each comp.interactions as interaction}
							<span class="interaction-badge">{interaction.replace(/_/g, ' ')}</span>
						{/each}
					</div>
				</section>
			{/if}

			{#if comp.emptyState}
				<section class="section">
					<h2 class="section-title">Empty State</h2>
					<div class="empty-state-preview">
						<p>"{comp.emptyState}"</p>
					</div>
				</section>
			{/if}

			{#if comp.loadingState}
				<section class="section">
					<h2 class="section-title">Loading State</h2>
					<code class="inline-code">{comp.loadingState}</code>
				</section>
			{/if}

			{#if comp.errorState}
				<section class="section">
					<h2 class="section-title">Error State</h2>
					<code class="inline-code">{comp.errorState}</code>
				</section>
			{/if}
		{/if}

		<!-- ANIMATION: durations, curves, springs -->
		{#if comp.kind === 'animation'}
			{#if comp.durations && Object.keys(comp.durations).length > 0}
				<section class="section">
					<h2 class="section-title">Durations</h2>
					<div class="timing-grid">
						{#each Object.entries(comp.durations) as [name, ms]}
							<div class="timing-item">
								<span class="timing-name">{humanize(name)}</span>
								<div class="timing-bar-container">
									<div
										class="timing-bar"
										style:width="{Math.min((ms / 2000) * 100, 100)}%"
									></div>
								</div>
								<code class="timing-value">{ms}ms</code>
							</div>
						{/each}
					</div>
				</section>
			{/if}

			{#if comp.curves && Object.keys(comp.curves).length > 0}
				<section class="section">
					<h2 class="section-title">Curves</h2>
					<div class="token-grid">
						{#each Object.entries(comp.curves) as [name, curve]}
							<div class="token-item">
								<span class="token-key">{humanize(name)}</span>
								<code class="token-val">{curve}</code>
							</div>
						{/each}
					</div>
				</section>
			{/if}

			{#if comp.springs && Object.keys(comp.springs).length > 0}
				<section class="section">
					<h2 class="section-title">Spring Configs</h2>
					{#each Object.entries(comp.springs) as [name, spring]}
						<div class="spring-card">
							<h3 class="spring-name">{humanize(name)}</h3>
							<div class="spring-params">
								<div class="spring-param">
									<span class="param-label">Mass</span>
									<span class="param-value">{spring.mass}</span>
								</div>
								<div class="spring-param">
									<span class="param-label">Stiffness</span>
									<span class="param-value">{spring.stiffness}</span>
								</div>
								<div class="spring-param">
									<span class="param-label">Damping</span>
									<span class="param-value">{spring.damping}</span>
								</div>
							</div>
						</div>
					{/each}
				</section>
			{/if}

			{#if comp.respects && comp.respects.length > 0}
				<section class="section">
					<h2 class="section-title">Respects</h2>
					<div class="badge-row">
						{#each comp.respects as flag}
							<span class="respect-badge">{flag.replace(/_/g, ' ')}</span>
						{/each}
					</div>
				</section>
			{/if}
		{/if}

		<!-- ── Failure modes ── -->
		{#if comp.failureModes.length > 0}
			<section class="section">
				<h2 class="section-title">Failure Modes</h2>
				<ul class="failure-list">
					{#each comp.failureModes as mode}
						<li class="failure-item">{mode}</li>
					{/each}
				</ul>
			</section>
		{/if}

		<!-- ── Safe change notes ── -->
		{#if comp.safeChangeNotes.length > 0}
			<section class="section">
				<h2 class="section-title">Safe Change Notes</h2>
				<ul class="safe-list">
					{#each comp.safeChangeNotes as note}
						<li class="safe-item">{note}</li>
					{/each}
				</ul>
			</section>
		{/if}

	{:else}
		<!-- Component not found -->
		<div class="not-found">
			<h1 class="not-found-title">Component Not Found</h1>
			<p class="not-found-text">No component named "{componentName}" in cluster "{cluster}".</p>
			<a href="/browse/{encodeURIComponent(cluster)}" class="back-link">
				\u2190 Back to {humanize(cluster)}
			</a>
		</div>
	{/if}
</div>

<style>
	/* ── Page layout ── */
	.detail-page {
		padding: 1rem 1rem 5rem;
		max-width: 48rem;
		margin: 0 auto;
	}

	@media (min-width: 640px) {
		.detail-page {
			padding: 1.5rem 1.5rem 2rem;
		}
	}

	/* ── Header ── */
	.comp-header {
		margin-bottom: 1.5rem;
	}

	.header-row {
		display: flex;
		align-items: center;
		gap: 0.75rem;
		flex-wrap: wrap;
	}

	.comp-title {
		font-size: 1.375rem;
		font-weight: 800;
		color: var(--color-text-primary);
		letter-spacing: -0.01em;
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
	}

	@media (min-width: 640px) {
		.comp-title {
			font-size: 1.625rem;
		}
	}

	.comp-full-name {
		margin-top: 0.25rem;
		font-size: 0.75rem;
		color: var(--color-text-muted);
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
	}

	.comp-purpose {
		margin-top: 0.5rem;
		font-size: 0.9375rem;
		color: var(--color-text-secondary);
		line-height: 1.5;
	}

	.comp-semantics {
		margin-top: 0.375rem;
		font-size: 0.8125rem;
		color: var(--color-text-muted);
		line-height: 1.6;
	}

	.header-meta {
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		gap: 0.5rem;
		margin-top: 0.75rem;
	}

	.status-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.125rem 0.5rem;
		font-size: 0.6875rem;
		font-weight: 600;
		text-transform: uppercase;
		border-radius: 9999px;
		background: rgba(234, 179, 8, 0.15);
		color: #eab308;
		border: 1px solid rgba(234, 179, 8, 0.3);
		min-height: auto;
		min-width: auto;
	}

	/* ── Sections ── */
	.section {
		margin-bottom: 1.5rem;
		padding-top: 0.5rem;
	}

	.section-title {
		font-size: 0.75rem;
		font-weight: 700;
		text-transform: uppercase;
		letter-spacing: 0.06em;
		color: var(--color-text-muted);
		margin-bottom: 0.625rem;
		padding-bottom: 0.375rem;
		border-bottom: 1px solid var(--color-border-default);
	}

	/* ── Relationships grid ── */
	.relationships-grid {
		display: grid;
		grid-template-columns: 1fr;
		gap: 0;
	}

	@media (min-width: 640px) {
		.relationships-grid {
			grid-template-columns: repeat(2, 1fr);
			gap: 0 1.5rem;
		}
	}

	/* ── Routes ── */
	.route-list {
		display: flex;
		flex-wrap: wrap;
		gap: 0.375rem;
	}

	.route-item {
		display: inline-flex;
		align-items: center;
		padding: 0.25rem 0.625rem;
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.8125rem;
		background: var(--color-surface-tertiary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.375rem;
		color: var(--color-text-secondary);
		min-height: auto;
		min-width: auto;
	}

	/* ── Answers ── */
	.answers-list {
		display: flex;
		flex-direction: column;
		gap: 0.375rem;
	}

	.answer-list {
		padding-left: 1.25rem;
		margin: 0;
	}

	.answer-list li {
		margin-bottom: 0.25rem;
		min-height: auto;
	}

	.answer-object {
		display: flex;
		flex-direction: column;
		gap: 0.25rem;
	}

	.answer-kv {
		display: flex;
		gap: 0.5rem;
		align-items: baseline;
		flex-wrap: wrap;
	}

	.answer-key {
		font-weight: 600;
		font-size: 0.8125rem;
		color: var(--color-text-secondary);
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
	}

	.answer-val {
		font-size: 0.8125rem;
		color: var(--color-text-muted);
	}

	.answer-json {
		font-size: 0.75rem;
		color: var(--color-text-muted);
		background: var(--color-surface-tertiary);
		padding: 0.375rem 0.5rem;
		border-radius: 0.25rem;
		overflow-x: auto;
		margin: 0.25rem 0;
	}

	.inline-link {
		color: var(--color-accent-hover);
		text-decoration: none;
		transition: color 0.15s ease;
		min-height: auto;
		min-width: auto;
	}

	.inline-link:hover {
		color: #a5b4fc;
		text-decoration: underline;
	}

	/* ── States table ── */
	.states-table-wrapper {
		overflow-x: auto;
		-webkit-overflow-scrolling: touch;
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
	}

	.data-table {
		width: 100%;
		border-collapse: collapse;
		font-size: 0.8125rem;
	}

	.data-table th {
		text-align: left;
		padding: 0.625rem 0.75rem;
		font-size: 0.6875rem;
		font-weight: 700;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		color: var(--color-text-muted);
		background: var(--color-surface-secondary);
		border-bottom: 1px solid var(--color-border-default);
		white-space: nowrap;
	}

	.data-table td {
		padding: 0.5rem 0.75rem;
		border-bottom: 1px solid var(--color-border-default);
		color: var(--color-text-secondary);
		vertical-align: top;
	}

	.data-table tr:last-child td {
		border-bottom: none;
	}

	.state-name, .col-name {
		font-weight: 600;
		color: var(--color-text-primary);
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.8125rem;
		white-space: nowrap;
	}

	.col-type {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		color: var(--color-accent-hover);
		font-size: 0.8125rem;
		white-space: nowrap;
	}

	.col-constraints {
		display: flex;
		flex-wrap: wrap;
		gap: 0.25rem;
	}

	.constraint-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.0625rem 0.375rem;
		font-size: 0.625rem;
		font-weight: 600;
		background: var(--color-surface-tertiary);
		color: var(--color-text-muted);
		border-radius: 0.25rem;
		white-space: nowrap;
		min-height: auto;
		min-width: auto;
	}

	.state-props {
		display: flex;
		flex-direction: column;
		gap: 0.125rem;
	}

	.state-kv {
		display: flex;
		gap: 0.375rem;
		align-items: baseline;
	}

	.state-key {
		font-weight: 600;
		font-size: 0.75rem;
		color: var(--color-text-secondary);
	}

	.state-val {
		font-size: 0.75rem;
		color: var(--color-text-muted);
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
	}

	/* ── Invariants ── */
	.invariants-list {
		display: flex;
		flex-direction: column;
		gap: 0.5rem;
	}

	.invariant-card {
		padding: 0.75rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
	}

	.invariant-rule {
		font-size: 0.875rem;
		color: var(--color-text-primary);
		line-height: 1.5;
		margin: 0;
	}

	.invariant-enforced {
		margin-top: 0.375rem;
		font-size: 0.75rem;
		color: var(--color-text-muted);
	}

	/* ── Preferences ── */
	.preferences-list {
		display: flex;
		flex-direction: column;
		gap: 0.5rem;
	}

	.pref-card {
		padding: 0.75rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
	}

	.pref-text {
		font-size: 0.875rem;
		color: var(--color-text-primary);
		margin: 0;
	}

	.pref-reason {
		margin-top: 0.25rem;
		font-size: 0.75rem;
		color: var(--color-text-muted);
		font-style: italic;
	}

	/* ── Foreign keys ── */
	.fk-list {
		display: flex;
		flex-direction: column;
		gap: 0.375rem;
	}

	.fk-item {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		padding: 0.5rem 0.75rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.375rem;
	}

	.fk-col {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.8125rem;
		color: var(--color-text-primary);
		font-weight: 600;
	}

	.fk-arrow {
		color: var(--color-text-muted);
	}

	.fk-ref {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.8125rem;
		color: var(--color-accent-hover);
		text-decoration: none;
		min-height: auto;
		min-width: auto;
	}

	.fk-ref:hover {
		text-decoration: underline;
	}

	.fk-ref-plain {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.8125rem;
		color: var(--color-text-muted);
	}

	/* ── Indexes ── */
	.index-list {
		display: flex;
		flex-direction: column;
		gap: 0.25rem;
	}

	.index-item {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		padding: 0.375rem 0.75rem;
		background: var(--color-surface-secondary);
		border-radius: 0.375rem;
	}

	.index-name {
		font-size: 0.8125rem;
		font-weight: 600;
		color: var(--color-text-primary);
	}

	.index-cols {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.75rem;
		color: var(--color-text-muted);
	}

	/* ── Triggers ── */
	.trigger-item {
		display: flex;
		flex-direction: column;
		gap: 0.125rem;
		padding: 0.5rem 0.75rem;
		background: var(--color-surface-secondary);
		border-radius: 0.375rem;
		margin-bottom: 0.375rem;
	}

	.trigger-name {
		font-size: 0.8125rem;
		font-weight: 600;
		color: var(--color-text-primary);
	}

	.trigger-desc {
		font-size: 0.75rem;
		color: var(--color-text-muted);
	}

	/* ── Badge rows ── */
	.badge-row {
		display: flex;
		flex-wrap: wrap;
		gap: 0.375rem;
	}

	.concern-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.1875rem 0.625rem;
		font-size: 0.75rem;
		font-weight: 600;
		background: rgba(139, 92, 246, 0.15);
		color: #c084fc;
		border: 1px solid rgba(139, 92, 246, 0.3);
		border-radius: 9999px;
		min-height: auto;
		min-width: auto;
	}

	.view-mode-badge, .interaction-badge {
		display: inline-flex;
		align-items: center;
		padding: 0.1875rem 0.625rem;
		font-size: 0.75rem;
		font-weight: 500;
		background: var(--color-surface-tertiary);
		color: var(--color-text-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.375rem;
		text-transform: capitalize;
		min-height: auto;
		min-width: auto;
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

	/* ── Token grid ── */
	.token-grid {
		display: grid;
		grid-template-columns: repeat(2, 1fr);
		gap: 0.5rem;
	}

	@media (min-width: 640px) {
		.token-grid {
			grid-template-columns: repeat(3, 1fr);
		}
	}

	.token-item {
		display: flex;
		flex-direction: column;
		gap: 0.125rem;
		padding: 0.5rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.375rem;
	}

	.token-key {
		font-size: 0.75rem;
		font-weight: 600;
		color: var(--color-text-secondary);
	}

	.token-val {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.75rem;
		color: var(--color-text-muted);
		word-break: break-all;
	}

	/* ── Mode groups ── */
	.mode-group {
		margin-bottom: 1rem;
	}

	.mode-name {
		font-size: 0.8125rem;
		font-weight: 700;
		color: var(--color-text-primary);
		margin-bottom: 0.375rem;
	}

	/* ── Screen meta ── */
	.screen-meta {
		display: flex;
		flex-direction: column;
		gap: 0.25rem;
	}

	.meta-row {
		display: flex;
		gap: 0.5rem;
		align-items: center;
	}

	.meta-label {
		font-size: 0.75rem;
		font-weight: 600;
		color: var(--color-text-muted);
	}

	.meta-value {
		font-size: 0.8125rem;
		color: var(--color-text-secondary);
	}

	.empty-state-preview {
		padding: 1rem;
		background: var(--color-surface-secondary);
		border: 1px dashed var(--color-border-hover);
		border-radius: 0.5rem;
		text-align: center;
		color: var(--color-text-muted);
		font-style: italic;
		font-size: 0.875rem;
	}

	.inline-code {
		display: inline-block;
		padding: 0.25rem 0.625rem;
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.8125rem;
		background: var(--color-surface-tertiary);
		border-radius: 0.375rem;
		color: var(--color-text-secondary);
		word-break: break-all;
	}

	/* ── Animation timing ── */
	.timing-grid {
		display: flex;
		flex-direction: column;
		gap: 0.5rem;
	}

	.timing-item {
		display: flex;
		align-items: center;
		gap: 0.625rem;
	}

	.timing-name {
		font-size: 0.8125rem;
		font-weight: 500;
		color: var(--color-text-secondary);
		min-width: 6rem;
		flex-shrink: 0;
	}

	.timing-bar-container {
		flex: 1;
		height: 0.375rem;
		background: var(--color-surface-tertiary);
		border-radius: 9999px;
		overflow: hidden;
	}

	.timing-bar {
		height: 100%;
		background: var(--color-accent);
		border-radius: 9999px;
		transition: width 0.3s ease;
	}

	.timing-value {
		font-family: ui-monospace, 'SF Mono', 'Cascadia Code', 'Segoe UI Mono', monospace;
		font-size: 0.75rem;
		color: var(--color-text-muted);
		font-variant-numeric: tabular-nums;
		min-width: 3.5rem;
		text-align: right;
	}

	/* ── Spring config ── */
	.spring-card {
		padding: 0.75rem;
		background: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		margin-bottom: 0.5rem;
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
		gap: 0.5rem;
	}

	.spring-param {
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 0.125rem;
	}

	.param-label {
		font-size: 0.625rem;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		color: var(--color-text-muted);
	}

	.param-value {
		font-size: 1.125rem;
		font-weight: 800;
		color: var(--color-accent);
		font-variant-numeric: tabular-nums;
	}

	/* ── Failure / safe notes ── */
	.failure-list, .safe-list {
		list-style: none;
		padding: 0;
		margin: 0;
		display: flex;
		flex-direction: column;
		gap: 0.375rem;
	}

	.failure-item {
		padding: 0.5rem 0.75rem;
		background: rgba(239, 68, 68, 0.08);
		border: 1px solid rgba(239, 68, 68, 0.2);
		border-radius: 0.375rem;
		font-size: 0.8125rem;
		color: var(--color-text-secondary);
		min-height: auto;
	}

	.safe-item {
		padding: 0.5rem 0.75rem;
		background: rgba(34, 197, 94, 0.08);
		border: 1px solid rgba(34, 197, 94, 0.2);
		border-radius: 0.375rem;
		font-size: 0.8125rem;
		color: var(--color-text-secondary);
		min-height: auto;
	}

	/* ── Not found ── */
	.not-found {
		text-align: center;
		padding: 3rem 1rem;
	}

	.not-found-title {
		font-size: 1.5rem;
		font-weight: 800;
		color: var(--color-text-primary);
	}

	.not-found-text {
		margin-top: 0.5rem;
		color: var(--color-text-muted);
	}

	.back-link {
		display: inline-flex;
		align-items: center;
		margin-top: 1rem;
		padding: 0.5rem 1rem;
		color: var(--color-accent);
		text-decoration: none;
		border-radius: 0.375rem;
		transition: background-color 0.15s ease;
	}

	.back-link:hover {
		background: rgba(99, 102, 241, 0.1);
	}
</style>
