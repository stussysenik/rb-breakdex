<script lang="ts">
	/**
	 * WhatIfPanel (Task 9.6)
	 *
	 * "What if I added...?" exploration panel. Sends the user's idea
	 * to the chat Edge Function with a special system prompt that
	 * reasons about cluster placement, stores, and dependencies.
	 *
	 * Mobile: full-width panel. Desktop: inline below input.
	 */

	import { stats } from '$lib/data';

	let query = $state('');
	let response = $state('');
	let loading = $state(false);
	let errorMsg = $state('');

	const WHAT_IF_SYSTEM_PROMPT = `The user is exploring what it would take to add a new capability to the Breakdex architecture — a breakdancing spaced-repetition practice app built with Flutter.

The system has ${stats.totalComponents} components across ${stats.totalClusters} clusters: ${Object.keys(stats.clusters).join(', ')}.
It has ${stats.totalTables} tables, ${stats.totalScreens} screens, ${stats.totalTokens} design tokens, and ${stats.totalAnimations} animations.

Reason about:
1. Where it fits in the cluster structure (which existing cluster, or does it need a new one?)
2. Which existing stores/tables it would need to read from or write to
3. What it depends on (existing services, DAOs, plugins)
4. What would depend on it (downstream consumers)
5. Suggest a DSL structure (Ruby component declaration) using the Breakdex DSL format

Be specific and reference actual cluster names and component patterns from the architecture.`;

	async function handleSubmit() {
		if (!query.trim() || loading) return;

		loading = true;
		errorMsg = '';
		response = '';

		try {
			const res = await fetch('/api/chat', {
				method: 'POST',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify({
					messages: [
						{ role: 'system', content: WHAT_IF_SYSTEM_PROMPT },
						{ role: 'user', content: `What if I added: ${query}` }
					]
				})
			});

			if (!res.ok) {
				const errData = await res.json().catch(() => ({ message: 'Unknown error' }));
				errorMsg = errData.message ?? `Error: ${res.status}`;
				return;
			}

			// Handle streaming SSE response
			if (res.headers.get('content-type')?.includes('text/event-stream')) {
				const reader = res.body?.getReader();
				const decoder = new TextDecoder();
				if (!reader) {
					errorMsg = 'No response stream available.';
					return;
				}

				let buffer = '';
				while (true) {
					const { done, value } = await reader.read();
					if (done) break;
					buffer += decoder.decode(value, { stream: true });

					const lines = buffer.split('\n');
					buffer = lines.pop() ?? '';

					for (const line of lines) {
						if (line.startsWith('data: ')) {
							const data = line.slice(6).trim();
							if (data === '[DONE]') break;
							try {
								const parsed = JSON.parse(data);
								const delta = parsed.choices?.[0]?.delta?.content;
								if (delta) response += delta;
							} catch {
								// Not valid JSON chunk — skip
							}
						}
					}
				}
			} else {
				// Handle JSON response
				const data = await res.json();
				response = data.choices?.[0]?.message?.content ?? data.response ?? JSON.stringify(data);
			}
		} catch (err) {
			errorMsg = 'Failed to reach AI provider. Chat requires connectivity.';
		} finally {
			loading = false;
		}
	}

	function handleKeydown(e: KeyboardEvent) {
		if (e.key === 'Enter' && !e.shiftKey) {
			e.preventDefault();
			handleSubmit();
		}
	}
</script>

<section class="what-if-panel">
	<h3 class="what-if-title">What If?</h3>
	<p class="what-if-description">
		Explore adding a new capability. The AI will reason about where it fits in the architecture.
	</p>

	<div class="what-if-input-row">
		<input
			type="text"
			class="what-if-input"
			placeholder="What if I added..."
			bind:value={query}
			onkeydown={handleKeydown}
			disabled={loading}
		/>
		<button
			class="what-if-submit"
			onclick={handleSubmit}
			disabled={loading || !query.trim()}
		>
			{#if loading}
				<span class="spinner"></span>
			{:else}
				Explore
			{/if}
		</button>
	</div>

	{#if errorMsg}
		<div class="what-if-error" role="alert">
			{errorMsg}
		</div>
	{/if}

	{#if response}
		<div class="what-if-response">
			<div class="what-if-response-header">AI Analysis</div>
			<div class="what-if-response-body">{response}</div>
		</div>
	{/if}
</section>

<style>
	.what-if-panel {
		background-color: var(--color-surface-secondary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.75rem;
		padding: 1rem;
	}

	.what-if-title {
		font-size: 1.125rem;
		font-weight: 600;
		color: var(--color-text-primary);
		margin: 0 0 0.25rem;
	}

	.what-if-description {
		font-size: 0.8125rem;
		color: var(--color-text-muted);
		margin: 0 0 0.75rem;
	}

	.what-if-input-row {
		display: flex;
		gap: 0.5rem;
	}

	.what-if-input {
		flex: 1;
		background-color: var(--color-surface-primary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		padding: 0.625rem 0.75rem;
		color: var(--color-text-primary);
		font-size: 0.875rem;
		min-height: var(--touch-min);
		outline: none;
		transition: border-color 0.15s ease;
	}

	.what-if-input:focus {
		border-color: var(--color-accent);
	}

	.what-if-input::placeholder {
		color: var(--color-text-muted);
	}

	.what-if-input:disabled {
		opacity: 0.5;
	}

	.what-if-submit {
		background-color: var(--color-accent);
		color: white;
		border: none;
		border-radius: 0.5rem;
		padding: 0 1rem;
		font-size: 0.875rem;
		font-weight: 500;
		cursor: pointer;
		min-height: var(--touch-min);
		min-width: var(--touch-min);
		display: flex;
		align-items: center;
		justify-content: center;
		transition: background-color 0.15s ease;
	}

	.what-if-submit:hover:not(:disabled) {
		background-color: var(--color-accent-hover);
	}

	.what-if-submit:disabled {
		opacity: 0.5;
		cursor: not-allowed;
	}

	.spinner {
		display: inline-block;
		width: 1rem;
		height: 1rem;
		border: 2px solid rgba(255, 255, 255, 0.3);
		border-top-color: white;
		border-radius: 50%;
		animation: spin 0.6s linear infinite;
	}

	@keyframes spin {
		to {
			transform: rotate(360deg);
		}
	}

	.what-if-error {
		margin-top: 0.75rem;
		padding: 0.625rem 0.75rem;
		background-color: color-mix(in srgb, var(--color-error) 15%, transparent);
		border: 1px solid color-mix(in srgb, var(--color-error) 30%, transparent);
		border-radius: 0.5rem;
		color: var(--color-error);
		font-size: 0.8125rem;
	}

	.what-if-response {
		margin-top: 0.75rem;
		background-color: var(--color-surface-primary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		overflow: hidden;
	}

	.what-if-response-header {
		padding: 0.5rem 0.75rem;
		background-color: var(--color-surface-tertiary);
		font-size: 0.75rem;
		font-weight: 600;
		color: var(--color-text-secondary);
		text-transform: uppercase;
		letter-spacing: 0.05em;
	}

	.what-if-response-body {
		padding: 0.75rem;
		font-size: 0.8125rem;
		color: var(--color-text-primary);
		line-height: 1.6;
		white-space: pre-wrap;
		word-break: break-word;
	}
</style>
