/**
 * POST /api/chat — streaming AI chat endpoint for architecture queries.
 *
 * Accepts a user message, optional context component names, and conversation
 * history. Builds a rich system prompt from the baked architecture data,
 * then forwards to a NIM / GLM / OpenAI-compatible chat completions API
 * with streaming enabled. Returns the response as an SSE stream.
 *
 * Provider detection priority: NIM_API_KEY → GLM_API_KEY → OPENAI_API_KEY → INFERENCE_API_KEY
 *
 * Note: Requires a server-capable adapter (not adapter-static) for production.
 * During `npm run dev`, SvelteKit's dev server handles this route natively.
 */

import { json } from '@sveltejs/kit';
import { env } from '$env/dynamic/private';
import type { RequestHandler } from './$types';
import { components, stats } from '$lib/data';
import type { Component } from '$lib/types';

/** Run this route as a Vercel Edge Function for low-latency streaming. */
export const config = { runtime: 'edge' };

// ── Rate Limiting ──────────────────────────────────────────────────────────

interface RateLimitEntry {
	count: number;
	windowStart: number;
}

const rateLimitMap = new Map<string, RateLimitEntry>();
const RATE_LIMIT_MAX = 30;
const RATE_LIMIT_WINDOW_MS = 60 * 60 * 1000; // 1 hour

function checkRateLimit(ip: string): { allowed: boolean; retryAfterSeconds?: number } {
	const now = Date.now();
	const entry = rateLimitMap.get(ip);

	if (!entry || now - entry.windowStart > RATE_LIMIT_WINDOW_MS) {
		rateLimitMap.set(ip, { count: 1, windowStart: now });
		return { allowed: true };
	}

	if (entry.count >= RATE_LIMIT_MAX) {
		const retryAfterSeconds = Math.ceil(
			(entry.windowStart + RATE_LIMIT_WINDOW_MS - now) / 1000
		);
		return { allowed: false, retryAfterSeconds };
	}

	entry.count++;
	return { allowed: true };
}

// ── Provider Detection ─────────────────────────────────────────────────────

interface ProviderConfig {
	apiKey: string;
	endpoint: string;
	model: string;
}

function detectProvider(env: Record<string, string | undefined>): ProviderConfig | null {
	if (env.NIM_API_KEY) {
		return {
			apiKey: env.NIM_API_KEY,
			endpoint: 'https://integrate.api.nvidia.com/v1/chat/completions',
			model: 'nvidia/llama-3.3-nemotron-super-49b-v1'
		};
	}

	if (env.GLM_API_KEY) {
		return {
			apiKey: env.GLM_API_KEY,
			endpoint: 'https://open.bigmodel.cn/api/paas/v4/chat/completions',
			model: 'glm-4-flash'
		};
	}

	if (env.OPENAI_API_KEY) {
		return {
			apiKey: env.OPENAI_API_KEY,
			endpoint: 'https://api.openai.com/v1/chat/completions',
			model: 'gpt-4o-mini'
		};
	}

	if (env.INFERENCE_API_KEY) {
		return {
			apiKey: env.INFERENCE_API_KEY,
			endpoint: 'https://api.openai.com/v1/chat/completions',
			model: 'gpt-4o-mini'
		};
	}

	return null;
}

// ── Context Injection ──────────────────────────────────────────────────────

/** Lookup table for components by name */
const componentsByName = new Map<string, Component>();
for (const c of components) {
	componentsByName.set(c.name, c);
}

/**
 * Serialize a component into a concise text block for the system prompt.
 * Includes identity, purpose, relationships, and key metadata.
 */
function serializeComponent(c: Component): string {
	const lines: string[] = [];
	lines.push(`### ${c.name} (${c.kind})`);
	if (c.cluster) lines.push(`Cluster: ${c.cluster}`);
	if (c.purpose) lines.push(`Purpose: ${c.purpose}`);
	if (c.semantics) lines.push(`Semantics: ${c.semantics}`);
	if (c.dependsOn?.length) lines.push(`- depends_on: ${c.dependsOn.join(', ')}`);
	if (c.readsFrom?.length) lines.push(`- reads_from: ${c.readsFrom.join(', ')}`);
	if (c.writesTo?.length) lines.push(`- writes_to: ${c.writesTo.join(', ')}`);
	if (c.rendersWith?.length) lines.push(`- renders_with: ${c.rendersWith.join(', ')}`);
	if (c.controlledBy?.length) lines.push(`- controlled_by: ${c.controlledBy.join(', ')}`);
	if (c.routes?.length) lines.push(`- routes: ${c.routes.join(', ')}`);
	if (c.columns?.length) {
		const colNames = c.columns.map((col) => `${col.name}(${col.type})`).join(', ');
		lines.push(`- columns: ${colNames}`);
	}
	if (c.owns?.length) lines.push(`- owns: ${c.owns.join(', ')}`);
	if (c.failureModes?.length) lines.push(`- failure_modes: ${c.failureModes.join('; ')}`);
	return lines.join('\n');
}

function buildContextBlock(contextComponentNames: string[]): string {
	// Cap at 15 components
	const names = contextComponentNames.slice(0, 15);
	const blocks: string[] = [];

	for (const name of names) {
		const comp = componentsByName.get(name);
		if (comp) {
			blocks.push(serializeComponent(comp));
		}
	}

	// Include system stats summary
	const statsSummary = [
		'## System Stats',
		`Total components: ${stats.totalComponents}`,
		`Tables: ${stats.totalTables} | Screens: ${stats.totalScreens} | Tokens: ${stats.totalTokens} | Animations: ${stats.totalAnimations}`,
		`Clusters: ${stats.totalClusters} | Edges: ${stats.totalEdges} | Cycles: ${stats.cycles}`
	].join('\n');

	return [statsSummary, '', '## Relevant Components', '', ...blocks].join('\n');
}

// ── System Prompt ──────────────────────────────────────────────────────────

const SYSTEM_PROMPT =
	'You are an expert architecture assistant for the Breakdex app. ' +
	'Answer questions using ONLY the architecture knowledge base provided. ' +
	'Be specific — reference exact component names, table names, column names, routes, and providers. ' +
	'Keep answers concise and grounded in the DSL data.';

// ── POST Handler ───────────────────────────────────────────────────────────

export const POST: RequestHandler = async ({ request, getClientAddress }) => {
	// Rate limiting
	let clientIp: string;
	try {
		clientIp = getClientAddress();
	} catch {
		clientIp = 'unknown';
	}

	const rateCheck = checkRateLimit(clientIp);
	if (!rateCheck.allowed) {
		return new Response(
			JSON.stringify({ error: 'Rate limit exceeded' }),
			{
				status: 429,
				headers: {
					'Content-Type': 'application/json',
					'Retry-After': String(Math.ceil((rateCheck.retryAfterSeconds ?? 3600) / 60))
				}
			}
		);
	}

	// Detect AI provider — uses SvelteKit's $env/dynamic/private
	const envSource: Record<string, string | undefined> = {
		NIM_API_KEY: env.NIM_API_KEY,
		GLM_API_KEY: env.GLM_API_KEY,
		OPENAI_API_KEY: env.OPENAI_API_KEY,
		INFERENCE_API_KEY: env.INFERENCE_API_KEY
	};

	const provider = detectProvider(envSource);
	if (!provider) {
		return json(
			{ error: 'No AI provider configured. Set NIM_API_KEY, GLM_API_KEY, or OPENAI_API_KEY.' },
			{ status: 503 }
		);
	}

	// Parse request body
	let body: {
		message: string;
		contextComponents: string[];
		history: Array<{ role: string; content: string }>;
	};

	try {
		body = await request.json();
	} catch {
		return json({ error: 'Invalid JSON body' }, { status: 400 });
	}

	const { message, contextComponents = [], history = [] } = body;

	if (!message || typeof message !== 'string') {
		return json({ error: 'Missing or invalid "message" field' }, { status: 400 });
	}

	// Build context
	const contextBlock = buildContextBlock(contextComponents);

	// Compose messages for the API
	const apiMessages = [
		{
			role: 'system',
			content: `${SYSTEM_PROMPT}\n\n---\n\n${contextBlock}`
		},
		// Include conversation history (last 10 exchanges)
		...history.slice(-20).map((h) => ({
			role: h.role as 'user' | 'assistant',
			content: h.content
		})),
		{
			role: 'user' as const,
			content: message
		}
	];

	// Forward to AI provider with streaming
	try {
		const apiResponse = await fetch(provider.endpoint, {
			method: 'POST',
			headers: {
				'Content-Type': 'application/json',
				Authorization: `Bearer ${provider.apiKey}`
			},
			body: JSON.stringify({
				model: provider.model,
				messages: apiMessages,
				stream: true,
				max_tokens: 1024,
				temperature: 0.3
			})
		});

		if (!apiResponse.ok) {
			const status = apiResponse.status >= 500 ? 502 : apiResponse.status;
			return json(
				{ error: `AI provider error: ${apiResponse.statusText}` },
				{ status }
			);
		}

		// Stream the response back as SSE
		return new Response(apiResponse.body, {
			status: 200,
			headers: {
				'Content-Type': 'text/event-stream',
				'Cache-Control': 'no-cache',
				Connection: 'keep-alive'
			}
		});
	} catch (err) {
		return json(
			{ error: 'Failed to connect to AI provider' },
			{ status: 502 }
		);
	}
};
