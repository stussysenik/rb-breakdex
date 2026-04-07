/**
 * Shared helpers for Breakdex Browse UI.
 *
 * Provides URL resolution, display name formatting, color mapping,
 * and cluster type classification for the architecture browser.
 */

import { components } from '$lib/data';
import type { Component, ComponentKind } from '$lib/types';

// ── Component lookup index (built once) ─────────────────────────────────────

/** Map from component name → component for O(1) lookups. */
const componentIndex = new Map<string, Component>();
for (const c of components) {
	componentIndex.set(c.name, c);
}

/**
 * Also index by short name (last segment after ::) for relationship references
 * that use short names like "moves_table" instead of full qualified names.
 */
const shortNameIndex = new Map<string, Component>();
for (const c of components) {
	const short = shortName(c.name);
	// Only store first match — avoids collisions
	if (!shortNameIndex.has(short)) {
		shortNameIndex.set(short, c);
	}
}

// ── URL helpers ─────────────────────────────────────────────────────────────

/**
 * Resolve a component name to its browse URL.
 *
 * Handles both fully-qualified names (Breakdex::Arsenal::MoveLibrary)
 * and short reference names (moves_table, FsrsScheduler).
 */
export function getComponentUrl(name: string): string | null {
	// Try full name first
	let comp = componentIndex.get(name);
	if (comp) {
		return `/browse/${encodeURIComponent(comp.cluster ?? 'unclustered')}/${encodeURIComponent(comp.name)}`;
	}

	// Try matching by short name (snake_case reference in relationships)
	comp = findComponentByRef(name);
	if (comp) {
		return `/browse/${encodeURIComponent(comp.cluster ?? 'unclustered')}/${encodeURIComponent(comp.name)}`;
	}

	return null;
}

/**
 * Find a component by a reference name (short name, snake_case, or PascalCase).
 *
 * The Ruby DSL uses short references like "moves_table" or "FsrsScheduler"
 * in relationship arrays. This resolves them to full Component objects.
 */
export function findComponentByRef(ref: string): Component | null {
	// Direct full-name match
	if (componentIndex.has(ref)) {
		return componentIndex.get(ref)!;
	}

	// Try short name index
	if (shortNameIndex.has(ref)) {
		return shortNameIndex.get(ref)!;
	}

	// Try matching against the last segment of all component names (case-insensitive)
	const refLower = ref.toLowerCase();
	for (const c of components) {
		const short = shortName(c.name).toLowerCase();
		if (short === refLower) {
			return c;
		}
	}

	// Try partial suffix match (e.g., "MoveLibrary" matches "Breakdex::Arsenal::MoveLibrary")
	for (const c of components) {
		if (c.name.endsWith(`::${ref}`)) {
			return c;
		}
	}

	return null;
}

/**
 * Get all components in a given cluster.
 */
export function getComponentsByCluster(cluster: string): Component[] {
	return components.filter((c) => c.cluster === cluster);
}

/**
 * Find a component by its full name within a cluster.
 */
export function findComponent(cluster: string, componentName: string): Component | null {
	return (
		components.find((c) => c.cluster === cluster && c.name === componentName) ??
		components.find((c) => c.name === componentName) ??
		null
	);
}

// ── Display helpers ─────────────────────────────────────────────────────────

/**
 * Extract the short display name from a fully-qualified component name.
 *
 * "Breakdex::Arsenal::MoveLibrary" → "MoveLibrary"
 * "moves_table" → "moves_table"
 */
export function shortName(fullName: string): string {
	const parts = fullName.split('::');
	return parts[parts.length - 1];
}

/**
 * Convert a PascalCase or camelCase name to a human-readable spaced string.
 *
 * "MoveLibrary" → "Move Library"
 * "FsrsScheduler" → "Fsrs Scheduler"
 */
export function humanize(name: string): string {
	return name
		.replace(/([a-z])([A-Z])/g, '$1 $2')
		.replace(/([A-Z]+)([A-Z][a-z])/g, '$1 $2');
}

/**
 * Truncate text to a maximum length with ellipsis.
 */
export function truncate(text: string, maxLength: number): string {
	if (text.length <= maxLength) return text;
	return text.slice(0, maxLength - 1) + '\u2026';
}

// ── Kind colors ─────────────────────────────────────────────────────────────

/** Color map for component kinds — HSL values for consistent theming. */
const KIND_COLORS: Record<ComponentKind, { bg: string; text: string; border: string }> = {
	feature: { bg: 'rgba(99, 102, 241, 0.15)', text: '#818cf8', border: 'rgba(99, 102, 241, 0.3)' },
	service: { bg: 'rgba(34, 197, 94, 0.15)', text: '#4ade80', border: 'rgba(34, 197, 94, 0.3)' },
	plugin: { bg: 'rgba(168, 85, 247, 0.15)', text: '#c084fc', border: 'rgba(168, 85, 247, 0.3)' },
	theme: { bg: 'rgba(236, 72, 153, 0.15)', text: '#f472b6', border: 'rgba(236, 72, 153, 0.3)' },
	system: { bg: 'rgba(251, 191, 36, 0.15)', text: '#fbbf24', border: 'rgba(251, 191, 36, 0.3)' },
	table: { bg: 'rgba(59, 130, 246, 0.15)', text: '#60a5fa', border: 'rgba(59, 130, 246, 0.3)' },
	token: { bg: 'rgba(244, 114, 182, 0.15)', text: '#f472b6', border: 'rgba(244, 114, 182, 0.3)' },
	screen: { bg: 'rgba(45, 212, 191, 0.15)', text: '#2dd4bf', border: 'rgba(45, 212, 191, 0.3)' },
	animation: { bg: 'rgba(251, 146, 60, 0.15)', text: '#fb923c', border: 'rgba(251, 146, 60, 0.3)' }
};

export function kindColor(kind: ComponentKind) {
	return KIND_COLORS[kind] ?? KIND_COLORS.feature;
}

// ── Cluster classification ──────────────────────────────────────────────────

export type ClusterType = 'spine' | 'plugin' | 'island' | 'cross-cutting' | 'data' | 'ui' | 'design';

/** Known cluster type mapping derived from the architecture. */
const CLUSTER_TYPES: Record<string, ClusterType> = {
	Arsenal: 'spine',
	ReviewEngine: 'spine',
	FlowGraph: 'plugin',
	Analytics: 'island',
	SyncInfrastructure: 'cross-cutting',
	DesignSystem: 'cross-cutting',
	DesignTokens: 'design',
	NativeBridge: 'plugin',
	Experimental: 'island',
	DataStores: 'data',
	Identity: 'cross-cutting',
	Modals: 'ui',
	Tabs: 'ui',
	Motion: 'design'
};

export function clusterType(cluster: string): ClusterType {
	return CLUSTER_TYPES[cluster] ?? 'island';
}

/** Accent colors per cluster — distinct HSL hues for visual variety. */
const CLUSTER_COLORS: Record<string, { accent: string; bg: string; border: string }> = {
	Arsenal: { accent: '#ef4444', bg: 'rgba(239, 68, 68, 0.08)', border: 'rgba(239, 68, 68, 0.25)' },
	ReviewEngine: { accent: '#f59e0b', bg: 'rgba(245, 158, 11, 0.08)', border: 'rgba(245, 158, 11, 0.25)' },
	FlowGraph: { accent: '#8b5cf6', bg: 'rgba(139, 92, 246, 0.08)', border: 'rgba(139, 92, 246, 0.25)' },
	Analytics: { accent: '#06b6d4', bg: 'rgba(6, 182, 212, 0.08)', border: 'rgba(6, 182, 212, 0.25)' },
	SyncInfrastructure: { accent: '#10b981', bg: 'rgba(16, 185, 129, 0.08)', border: 'rgba(16, 185, 129, 0.25)' },
	DesignSystem: { accent: '#ec4899', bg: 'rgba(236, 72, 153, 0.08)', border: 'rgba(236, 72, 153, 0.25)' },
	DesignTokens: { accent: '#f472b6', bg: 'rgba(244, 114, 182, 0.08)', border: 'rgba(244, 114, 182, 0.25)' },
	NativeBridge: { accent: '#a855f7', bg: 'rgba(168, 85, 247, 0.08)', border: 'rgba(168, 85, 247, 0.25)' },
	Experimental: { accent: '#f97316', bg: 'rgba(249, 115, 22, 0.08)', border: 'rgba(249, 115, 22, 0.25)' },
	DataStores: { accent: '#3b82f6', bg: 'rgba(59, 130, 246, 0.08)', border: 'rgba(59, 130, 246, 0.25)' },
	Identity: { accent: '#fbbf24', bg: 'rgba(251, 191, 36, 0.08)', border: 'rgba(251, 191, 36, 0.25)' },
	Modals: { accent: '#2dd4bf', bg: 'rgba(45, 212, 191, 0.08)', border: 'rgba(45, 212, 191, 0.25)' },
	Tabs: { accent: '#22d3ee', bg: 'rgba(34, 211, 238, 0.08)', border: 'rgba(34, 211, 238, 0.25)' },
	Motion: { accent: '#fb923c', bg: 'rgba(251, 146, 60, 0.08)', border: 'rgba(251, 146, 60, 0.25)' }
};

export function clusterColor(cluster: string) {
	return (
		CLUSTER_COLORS[cluster] ?? {
			accent: '#6366f1',
			bg: 'rgba(99, 102, 241, 0.08)',
			border: 'rgba(99, 102, 241, 0.25)'
		}
	);
}

/** Cluster type badge label and style. */
const CLUSTER_TYPE_STYLES: Record<ClusterType, { label: string; color: string }> = {
	spine: { label: 'Spine', color: '#ef4444' },
	plugin: { label: 'Plugin', color: '#a855f7' },
	island: { label: 'Island', color: '#06b6d4' },
	'cross-cutting': { label: 'Cross-cutting', color: '#10b981' },
	data: { label: 'Data', color: '#3b82f6' },
	ui: { label: 'UI', color: '#2dd4bf' },
	design: { label: 'Design', color: '#f472b6' }
};

export function clusterTypeStyle(type: ClusterType) {
	return CLUSTER_TYPE_STYLES[type] ?? CLUSTER_TYPE_STYLES.island;
}

// ── Color detection ─────────────────────────────────────────────────────────

/** Check if a string value looks like a CSS color (hex, rgb, hsl). */
export function isColorValue(value: string): boolean {
	if (typeof value !== 'string') return false;
	return /^#([0-9a-fA-F]{3,8})$/.test(value) || /^(rgb|hsl)a?\(/.test(value);
}
