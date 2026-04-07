/**
 * Ideate Edge Function (Task 9.3)
 *
 * POST /api/ideate
 * Accepts a gap list, graph summary, and system stats. Sends them
 * to the configured LLM provider (NIM → GLM → OpenAI) and returns
 * 3-5 prioritized suggestions for what to build next.
 *
 * Response: JSON array of Suggestion objects (one-shot, not streaming).
 */

import { json, error } from '@sveltejs/kit';
import { env } from '$env/dynamic/private';
import type { RequestHandler } from './$types';
import type { Gap, Suggestion } from '$lib/gaps';

// ── Provider Detection (mirrors Inference::PROVIDERS priority) ──────────────

interface ProviderConfig {
	name: string;
	baseUrl: string;
	model: string;
	apiKey: string;
}

function detectProvider(): ProviderConfig | null {
	// Priority: NIM → GLM → OpenAI → custom
	// Uses SvelteKit's $env/dynamic/private — keys stay server-side.
	const nimKey = env.NIM_API_KEY ?? '';
	if (nimKey) {
		return {
			name: 'nim',
			baseUrl: 'https://integrate.api.nvidia.com/v1',
			model: 'meta/llama-3.1-70b-instruct',
			apiKey: nimKey
		};
	}

	const glmKey = env.GLM_API_KEY ?? '';
	if (glmKey) {
		return {
			name: 'glm',
			baseUrl: 'https://open.bigmodel.cn/api/paas/v4',
			model: 'glm-4-flash',
			apiKey: glmKey
		};
	}

	const openaiKey = env.OPENAI_API_KEY ?? '';
	if (openaiKey) {
		return {
			name: 'openai',
			baseUrl: 'https://api.openai.com/v1',
			model: 'gpt-4o-mini',
			apiKey: openaiKey
		};
	}

	return null;
}

// ── System Prompt ───────────────────────────────────────────────────────────

const SYSTEM_PROMPT = `You are the Breakdex Architecture Advisor. You analyze gaps in a breakdancing practice app's architecture and suggest what to build next.

Rules:
- Return ONLY a JSON array of suggestion objects. No markdown, no explanation outside the array.
- Each suggestion must have: title (string), description (string), effort ("S" | "M" | "L"), cluster (string), rationale (string).
- Suggest 3-5 items, ordered by priority (most impactful first).
- Ground every rationale in the dependency graph data provided.
- Effort guide: S = < 1 day, M = 1-3 days, L = 3+ days.`;

// ── Handler ─────────────────────────────────────────────────────────────────

export const prerender = false;

export const POST: RequestHandler = async ({ request }) => {
	const provider = detectProvider();
	if (!provider) {
		return error(503, {
			message: 'No AI provider configured. Set NIM_API_KEY, GLM_API_KEY, or OPENAI_API_KEY.'
		});
	}

	let body: { gaps: Gap[]; graphSummary: object; stats: object };
	try {
		body = await request.json();
	} catch {
		return error(400, { message: 'Invalid JSON body.' });
	}

	const { gaps, graphSummary, stats: systemStats } = body;
	if (!gaps || !Array.isArray(gaps)) {
		return error(400, { message: 'Body must include a `gaps` array.' });
	}

	// Build the user prompt with context
	const userPrompt = `Here are the detected gaps in the Breakdex architecture:

${JSON.stringify(gaps.slice(0, 20), null, 2)}

System stats:
${JSON.stringify(systemStats, null, 2)}

Graph summary (edge type distribution):
${JSON.stringify(graphSummary, null, 2)}

Given these gaps, suggest 3-5 prioritized things to build next. For each suggestion, provide: title, description, effort estimate (S/M/L), affected cluster, and rationale grounded in the dependency graph. Return ONLY a JSON array.`;

	try {
		const response = await fetch(`${provider.baseUrl}/chat/completions`, {
			method: 'POST',
			headers: {
				'Content-Type': 'application/json',
				Authorization: `Bearer ${provider.apiKey}`
			},
			body: JSON.stringify({
				model: provider.model,
				messages: [
					{ role: 'system', content: SYSTEM_PROMPT },
					{ role: 'user', content: userPrompt }
				],
				temperature: 0.7,
				max_tokens: 2000
			})
		});

		if (!response.ok) {
			const errText = await response.text();
			console.error(`[ideate] ${provider.name} returned ${response.status}:`, errText);
			return error(502, {
				message: `Upstream ${provider.name} error (${response.status}).`
			});
		}

		const data = await response.json();
		const content = data.choices?.[0]?.message?.content ?? '[]';

		// Parse the LLM response — it should be a JSON array
		let suggestions: Suggestion[];
		try {
			// Strip markdown code fences if present
			const cleaned = content.replace(/```json\n?/g, '').replace(/```\n?/g, '').trim();
			suggestions = JSON.parse(cleaned);
			if (!Array.isArray(suggestions)) {
				suggestions = [];
			}
		} catch {
			console.error('[ideate] Failed to parse LLM response as JSON:', content);
			suggestions = [];
		}

		return json({ suggestions, provider: provider.name });
	} catch (err) {
		console.error('[ideate] Fetch error:', err);
		return error(502, {
			message: 'Failed to reach AI provider. Check connectivity and API key.'
		});
	}
};
