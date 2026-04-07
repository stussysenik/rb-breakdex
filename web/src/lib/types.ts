/**
 * TypeScript interfaces for the Breakdex architecture data.
 *
 * These types mirror the Ruby DSL's `full_contract` output after
 * snake_case → camelCase key transformation. Generated from:
 *   - lib/breakdex/component.rb  (base contract + full_contract)
 *   - lib/breakdex/types.rb      (Table, Token, Screen, Animation)
 *   - `bundle exec breakdex contracts --format json`
 */

// ── Component (the universal node) ───────────────────────────────────────────

export type ComponentKind =
	| 'feature'
	| 'service'
	| 'plugin'
	| 'theme'
	| 'system'
	| 'table'
	| 'token'
	| 'screen'
	| 'animation';

export interface SourceLocation {
	file: string;
	lineStart: number;
}

export interface Invariant {
	rule: string;
	enforcedBy: string | null;
}

export interface Preference {
	use: string;
	over: string;
	reason: string;
}

/** A single table column definition. */
export interface ColumnDefinition {
	name: string;
	type: string;
	notNull?: boolean;
	nullable?: boolean;
	default?: string | number | boolean;
	enum?: string[];
	semantics?: string;
	since?: string;
	minLength?: number;
}

export interface ForeignKey {
	column: string;
	references: string;
}

export interface TableIndex {
	name: string;
	columns: string[];
}

export interface TableTrigger {
	name: string;
	description: string;
}

export interface SpringConfig {
	mass: number;
	stiffness: number;
	damping: number;
}

/**
 * The main component interface — every architecture node.
 *
 * Base fields are always present. Type-specific fields (columns, values,
 * tab, durations, etc.) are optional and appear only on the relevant kind.
 */
export interface Component {
	// ── Identity ──
	name: string;
	kind: ComponentKind;
	cluster: string | null;

	// ── Base contract fields ──
	owns: string[];
	reads: string[];
	writes: string[];
	controlledBy: string[];
	failureModes: string[];
	safeChangeNotes: string[];

	// ── Scalar metadata (optional) ──
	purpose?: string;
	semantics?: string;
	platform?: string;
	language?: string;
	file?: string;
	sourceLocation?: SourceLocation | null;
	status?: string[];

	// ── Relationship edges (optional — empty arrays omitted) ──
	dependsOn?: string[];
	readsFrom?: string[];
	writesTo?: string[];
	rendersWith?: string[];
	editedBy?: string[];
	configuredBy?: string[];
	touches?: string[];
	breaksIf?: string[];
	validatedBy?: string[];
	routes?: string[];

	// ── Semantic layer (optional) ──
	answers?: Record<string, string | string[] | Record<string, unknown>>;
	states?: Record<string, Record<string, unknown>>;
	invariants?: Invariant[];
	preferences?: Preference[];

	// ── Table-specific ──
	columns?: ColumnDefinition[];
	concerns?: string[];
	foreignKeys?: ForeignKey[];
	indexes?: TableIndex[];
	primaryKey?: string[];
	triggers?: TableTrigger[];

	// ── Token-specific ──
	values?: Record<string, string | Record<string, unknown>>;
	modes?: Record<string, Record<string, string>>;
	scale?: Record<string, string | number | Record<string, unknown>>;

	// ── Screen-specific ──
	tab?: string | null;
	viewModes?: string[];
	interactions?: string[];
	modal?: boolean;
	emptyState?: string | null;
	loadingState?: string | null;
	errorState?: string | null;

	// ── Animation-specific ──
	durations?: Record<string, number>;
	curves?: Record<string, string>;
	springs?: Record<string, SpringConfig>;
	respects?: string[];
}

// ── Graph ────────────────────────────────────────────────────────────────────

export interface GraphEdge {
	from: string;
	to: string;
	type: string;
}

export interface GraphData {
	edges: GraphEdge[];
	cycles: string[][];
}

// ── System Stats ─────────────────────────────────────────────────────────────

export interface ClusterInfo {
	count: number;
	kinds: string[];
}

export interface SystemStats {
	totalComponents: number;
	totalTables: number;
	totalScreens: number;
	totalTokens: number;
	totalAnimations: number;
	totalEdges: number;
	totalClusters: number;
	cycles: number;
	clusters: Record<string, ClusterInfo>;
	edgeTypes: Record<string, number>;
}
