/**
 * Gap Detection Engine (Tasks 9.1 & 9.2)
 *
 * Analyzes the Breakdex architecture data to find gaps — missing
 * semantics, orphaned tables, unreachable screens, low-coverage
 * clusters, and isolated components. Each gap is scored by its
 * downstream blast radius so the most impactful gaps surface first.
 */

import { components, graph, stats } from '$lib/data';
import type { Component, GraphEdge } from '$lib/types';

// ── Gap Types ───────────────────────────────────────────────────────────────

export type GapSeverity = 'critical' | 'important' | 'nice-to-have';

export interface Gap {
	/** Stable identifier (slug derived from the detection rule + affected component). */
	id: string;
	/** Human-readable one-liner. */
	title: string;
	/** Longer explanation of why this matters. */
	description: string;
	/** Triage bucket. */
	severity: GapSeverity;
	/** Which cluster this gap lives in (null for cross-cutting gaps). */
	cluster: string | null;
	/** Fully-qualified component names affected. */
	affectedComponents: string[];
	/** Composite priority score (higher = fix sooner). Set by `rankGaps`. */
	score: number;
}

export interface GapSummary {
	total: number;
	critical: number;
	important: number;
	niceToHave: number;
}

// ── Suggestion Types (from NIM) ─────────────────────────────────────────────

export type EffortEstimate = 'S' | 'M' | 'L';

export interface Suggestion {
	title: string;
	description: string;
	effort: EffortEstimate;
	cluster: string;
	rationale: string;
}

export interface CachedSuggestions {
	suggestions: Suggestion[];
	buildTimestamp: string;
	fetchedAt: string;
}

// ── Helpers ─────────────────────────────────────────────────────────────────

/**
 * Build adjacency list: component name → list of components that depend on it.
 * "depend on" means any edge pointing *to* this component (reverse direction).
 */
function buildReverseAdjacency(edges: GraphEdge[]): Map<string, Set<string>> {
	const rev = new Map<string, Set<string>>();
	for (const e of edges) {
		if (!rev.has(e.to)) rev.set(e.to, new Set());
		rev.get(e.to)!.add(e.from);
		if (!rev.has(e.from)) rev.set(e.from, new Set());
	}
	return rev;
}

/**
 * BFS: count how many unique components are transitively reachable
 * from `start` in the reverse adjacency (= downstream dependents).
 */
function countTransitiveDependents(
	start: string,
	reverseAdj: Map<string, Set<string>>
): number {
	const visited = new Set<string>();
	const queue = [start];
	while (queue.length > 0) {
		const node = queue.shift()!;
		if (visited.has(node)) continue;
		visited.add(node);
		const neighbors = reverseAdj.get(node);
		if (neighbors) {
			for (const n of neighbors) {
				if (!visited.has(n)) queue.push(n);
			}
		}
	}
	// Subtract 1 to exclude the starting node itself.
	return Math.max(0, visited.size - 1);
}

/** Compute cluster semantic coverage: fraction of components with non-empty semantics. */
function clusterSemanticsCoverage(clusterName: string, comps: Component[]): number {
	const inCluster = comps.filter((c) => c.cluster === clusterName);
	if (inCluster.length === 0) return 1;
	const withSemantics = inCluster.filter((c) => c.semantics && c.semantics.trim().length > 0);
	return withSemantics.length / inCluster.length;
}

// ── 9.1: Gap Detection ─────────────────────────────────────────────────────

/**
 * Detect all architecture gaps from the baked data.
 * Returns un-ranked gaps (score = 0). Call `rankGaps` to prioritize.
 */
export function detectGaps(): Gap[] {
	const gaps: Gap[] = [];
	const allReadsFrom = new Set<string>();

	// Collect all short table names that appear in any component's readsFrom
	for (const c of components) {
		if (c.readsFrom) {
			for (const r of c.readsFrom) {
				allReadsFrom.add(r);
			}
		}
	}

	for (const comp of components) {
		// ── Rule 1: Missing semantics AND missing purpose → important ──
		const hasSemantics = comp.semantics && comp.semantics.trim().length > 0;
		const hasPurpose = comp.purpose && comp.purpose.trim().length > 0;
		if (!hasSemantics && !hasPurpose) {
			gaps.push({
				id: `missing-semantics-purpose--${slugify(comp.name)}`,
				title: `${shortName(comp.name)} has no semantics or purpose`,
				description: `The component "${comp.name}" is missing both a semantics description and a purpose statement. This makes it hard to understand its role in the architecture.`,
				severity: 'important',
				cluster: comp.cluster,
				affectedComponents: [comp.name],
				score: 0
			});
		}

		// ── Rule 2: Orphaned table — no reader references this table ──
		if (comp.kind === 'table') {
			const snakeName = toSnakeCase(comp.name.split('::').pop() ?? '');
			if (!allReadsFrom.has(snakeName)) {
				gaps.push({
					id: `orphaned-table--${slugify(comp.name)}`,
					title: `${shortName(comp.name)} has no readers`,
					description: `The table "${comp.name}" is not referenced in any component's readsFrom list. It may be dead storage or missing read relationships.`,
					severity: 'critical',
					cluster: comp.cluster,
					affectedComponents: [comp.name],
					score: 0
				});
			}
		}

		// ── Rule 3: Screen with no routes → unreachable ──
		if (comp.kind === 'screen') {
			if (!comp.routes || comp.routes.length === 0) {
				gaps.push({
					id: `unreachable-screen--${slugify(comp.name)}`,
					title: `${shortName(comp.name)} has no routes`,
					description: `The screen "${comp.name}" has no routes defined, making it unreachable via navigation.`,
					severity: 'important',
					cluster: comp.cluster,
					affectedComponents: [comp.name],
					score: 0
				});
			}
		}

		// ── Rule 5: Isolated component — no edges at all ──
		const hasDeps = comp.dependsOn && comp.dependsOn.length > 0;
		const hasReads = comp.readsFrom && comp.readsFrom.length > 0;
		const hasWrites = comp.writesTo && comp.writesTo.length > 0;
		if (!hasDeps && !hasReads && !hasWrites) {
			gaps.push({
				id: `isolated-component--${slugify(comp.name)}`,
				title: `${shortName(comp.name)} is isolated`,
				description: `The component "${comp.name}" has no dependsOn, readsFrom, or writesTo relationships. It may be a leaf node or missing edge declarations.`,
				severity: 'nice-to-have',
				cluster: comp.cluster,
				affectedComponents: [comp.name],
				score: 0
			});
		}
	}

	// ── Rule 4: Cluster with < 50% semantic coverage ──
	const clusterNames = Object.keys(stats.clusters);
	for (const clusterName of clusterNames) {
		const coverage = clusterSemanticsCoverage(clusterName, components);
		if (coverage < 0.5) {
			const inCluster = components
				.filter((c) => c.cluster === clusterName)
				.map((c) => c.name);
			gaps.push({
				id: `low-coverage--${slugify(clusterName)}`,
				title: `${clusterName} cluster has low semantic coverage (${Math.round(coverage * 100)}%)`,
				description: `Only ${Math.round(coverage * 100)}% of components in the "${clusterName}" cluster have semantics defined. Rich semantics enable better search, chat context, and gap detection.`,
				severity: 'nice-to-have',
				cluster: clusterName,
				affectedComponents: inCluster,
				score: 0
			});
		}
	}

	return gaps;
}

// ── 9.2: Dependency-Aware Priority Ranking ──────────────────────────────────

/**
 * Score and rank gaps by their architectural impact.
 *
 * Scoring formula per gap:
 *   score = (downstreamCount * 3) + (blastRadius * 5) + (clusterIncompleteness * 2)
 *
 * - downstreamCount: components transitively depending on the affected component
 * - blastRadius: components whose breaksIf mentions the affected component
 * - clusterIncompleteness: (1 - coverage) scaled to 0-10 range
 */
export function rankGaps(gaps: Gap[]): Gap[] {
	const reverseAdj = buildReverseAdjacency(graph.edges);

	// Precompute breaksIf references: target name → set of components that break
	const breaksIfMap = new Map<string, Set<string>>();
	for (const comp of components) {
		if (comp.breaksIf) {
			for (const target of comp.breaksIf) {
				if (!breaksIfMap.has(target)) breaksIfMap.set(target, new Set());
				breaksIfMap.get(target)!.add(comp.name);
			}
		}
	}

	const scored = gaps.map((gap) => {
		let downstreamCount = 0;
		let blastRadius = 0;

		for (const affected of gap.affectedComponents) {
			// Downstream: BFS through reverse adjacency
			downstreamCount += countTransitiveDependents(affected, reverseAdj);

			// Blast radius: how many components have breaksIf referencing this one
			// Check both the full name and the snake_case short name
			const shortSnake = toSnakeCase(affected.split('::').pop() ?? '');
			const breakers1 = breaksIfMap.get(affected);
			const breakers2 = breaksIfMap.get(shortSnake);
			const allBreakers = new Set<string>();
			if (breakers1) breakers1.forEach((b) => allBreakers.add(b));
			if (breakers2) breakers2.forEach((b) => allBreakers.add(b));
			blastRadius += allBreakers.size;
		}

		// Cluster incompleteness
		const coverage = gap.cluster
			? clusterSemanticsCoverage(gap.cluster, components)
			: 1;
		const clusterIncompleteness = Math.round((1 - coverage) * 10);

		// Severity base score
		const severityBase =
			gap.severity === 'critical' ? 20 : gap.severity === 'important' ? 10 : 0;

		const score =
			severityBase + downstreamCount * 3 + blastRadius * 5 + clusterIncompleteness * 2;

		return { ...gap, score };
	});

	// Sort descending by score
	scored.sort((a, b) => b.score - a.score);
	return scored;
}

/**
 * Convenience: detect gaps and rank them in one call.
 */
export function analyzeGaps(): Gap[] {
	return rankGaps(detectGaps());
}

/**
 * Compute summary counts from a gap list.
 */
export function summarizeGaps(gaps: Gap[]): GapSummary {
	return {
		total: gaps.length,
		critical: gaps.filter((g) => g.severity === 'critical').length,
		important: gaps.filter((g) => g.severity === 'important').length,
		niceToHave: gaps.filter((g) => g.severity === 'nice-to-have').length
	};
}

// ── String Helpers ──────────────────────────────────────────────────────────

function slugify(s: string): string {
	return s
		.replace(/::/g, '-')
		.replace(/([a-z0-9])([A-Z])/g, '$1-$2')
		.toLowerCase()
		.replace(/[^a-z0-9-]/g, '-')
		.replace(/-+/g, '-');
}

function shortName(fullName: string): string {
	const parts = fullName.split('::');
	return parts[parts.length - 1];
}

function toSnakeCase(s: string): string {
	return s.replace(/([a-z0-9])([A-Z])/g, '$1_$2').toLowerCase();
}
