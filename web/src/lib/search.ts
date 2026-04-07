/**
 * Fuzzy search index over the Breakdex architecture knowledge base.
 *
 * Uses Fuse.js with weighted keys so that semantic/answer fields
 * rank higher — a query like "what triggers a review" surfaces
 * components whose `answers` or `states` mention reviews, not just
 * those with "review" in the name.
 *
 * Exported `search()` returns Fuse results with scores and match info.
 */

import Fuse, { type FuseResult } from 'fuse.js';
import { components } from './data';
import type { Component } from './types';

/** Flattened record used as Fuse search document. */
interface SearchDocument {
	/** Original component reference */
	component: Component;
	/** Component name (weight 1.0) */
	name: string;
	/** Purpose string (weight 1.0) */
	purpose: string;
	/** Semantics string (weight 2.0) */
	semantics: string;
	/** Flattened answer question keys (weight 3.0) */
	answerKeys: string;
	/** Flattened state condition keys (weight 2.0) */
	stateKeys: string;
	/** Column names for table-kind components (weight 1.5) */
	columnNames: string;
	/** Routes for screen-kind components (weight 1.5) */
	routeNames: string;
	/** Cluster name for grouping (weight 0.5) */
	cluster: string;
	/** Component kind for filtering (weight 0.5) */
	kind: string;
}

/**
 * Build a flat search document from a Component.
 * Joins array/record fields into single strings so Fuse can index them.
 */
function toSearchDocument(c: Component): SearchDocument {
	const answerKeys = c.answers ? Object.keys(c.answers).join(' ') : '';
	const stateKeys = c.states ? Object.keys(c.states).join(' ') : '';
	const columnNames = c.columns ? c.columns.map((col) => col.name).join(' ') : '';
	const routeNames = c.routes ? c.routes.join(' ') : '';

	return {
		component: c,
		name: c.name,
		purpose: c.purpose ?? '',
		semantics: c.semantics ?? '',
		answerKeys,
		stateKeys,
		columnNames,
		routeNames,
		cluster: c.cluster ?? '',
		kind: c.kind
	};
}

const documents = components.map(toSearchDocument);

const fuse = new Fuse(documents, {
	keys: [
		{ name: 'name', weight: 1.0 },
		{ name: 'purpose', weight: 1.0 },
		{ name: 'semantics', weight: 2.0 },
		{ name: 'answerKeys', weight: 3.0 },
		{ name: 'stateKeys', weight: 2.0 },
		{ name: 'columnNames', weight: 1.5 },
		{ name: 'routeNames', weight: 1.5 },
		{ name: 'cluster', weight: 0.5 },
		{ name: 'kind', weight: 0.5 }
	],
	threshold: 0.4,
	includeScore: true,
	includeMatches: true,
	// Return enough results for grouping by kind
	limit: 30
});

export type SearchResult = FuseResult<SearchDocument>;

/**
 * Run a fuzzy search against the architecture knowledge base.
 * Returns ranked results with scores (lower = better match) and
 * highlighted match ranges.
 */
export function search(query: string): SearchResult[] {
	if (!query.trim()) return [];
	return fuse.search(query.trim());
}
