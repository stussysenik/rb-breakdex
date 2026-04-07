<script lang="ts">
	/**
	 * ForceGraph — Interactive dependency graph visualization (Tasks 6.1–6.12)
	 *
	 * Renders the Breakdex architecture as a force-directed graph using d3-force
	 * for layout and raw SVG for rendering. Svelte 5 runes ($state, $effect, $derived)
	 * manage all reactive state. Mobile-first with 44px touch targets.
	 *
	 * Cluster colors, kind shapes, edge styles, blast radius highlighting,
	 * cycle detection, drag/zoom/pan, and responsive layout are all built in.
	 */

	import {
		forceSimulation,
		forceLink,
		forceManyBody,
		forceCenter,
		forceCollide,
		type SimulationNodeDatum,
		type SimulationLinkDatum
	} from 'd3-force';
	import { zoom as d3Zoom, type ZoomBehavior } from 'd3-zoom';
	import { select } from 'd3-selection';
	import { drag as d3Drag } from 'd3-drag';
	import type { Component, GraphData } from '$lib/types';

	// ── Props ───────────────────────────────────────────────────────────────────

	interface Props {
		components: Component[];
		graphData: GraphData;
	}

	let { components, graphData }: Props = $props();

	// ── Constants ────────────────────────────────────────────────────────────────

	/** Cluster → hex color map (8+ distinct for dark backgrounds) */
	const CLUSTER_COLORS: Record<string, string> = {
		Arsenal: '#ef4444',
		ReviewEngine: '#f97316',
		FlowGraph: '#eab308',
		Analytics: '#22c55e',
		SyncInfrastructure: '#06b6d4',
		DesignSystem: '#8b5cf6',
		NativeBridge: '#ec4899',
		Experimental: '#6366f1',
		DataStores: '#14b8a6',
		DesignTokens: '#a78bfa',
		Identity: '#f472b6',
		Motion: '#fbbf24',
		Modals: '#38bdf8',
		Tabs: '#fb923c',
		Unknown: '#71717a'
	};

	/** Edge type → visual style */
	const EDGE_STYLES: Record<string, { dash: string; color: string; label: string }> = {
		depends_on: { dash: '', color: '#525252', label: 'Depends On' },
		reads_from: { dash: '6 3', color: '#6b7280', label: 'Reads From' },
		writes_to: { dash: '', color: '#4b5563', label: 'Writes To' },
		breaks_if: { dash: '', color: '#ef4444', label: 'Breaks If' },
		foreign_key: { dash: '2 4', color: '#9ca3af', label: 'Foreign Key' },
		renders_with: { dash: '8 4', color: '#6366f1', label: 'Renders With' },
		edited_by: { dash: '4 2', color: '#8b5cf6', label: 'Edited By' },
		configured_by: { dash: '3 3', color: '#06b6d4', label: 'Configured By' },
		touches: { dash: '', color: '#3f3f46', label: 'Touches' },
		validated_by: { dash: '5 5', color: '#22c55e', label: 'Validated By' }
	};

	const ALL_EDGE_TYPES = Object.keys(EDGE_STYLES);

	/** Kind → shape name (used in rendering) */
	type ShapeKind =
		| 'circle'
		| 'diamond'
		| 'rect'
		| 'hexagon'
		| 'triangle'
		| 'roundedRect'
		| 'octagon'
		| 'star'
		| 'pentagon';
	const KIND_SHAPES: Record<string, ShapeKind> = {
		feature: 'circle',
		service: 'diamond',
		table: 'rect',
		screen: 'hexagon',
		plugin: 'triangle',
		theme: 'roundedRect',
		system: 'octagon',
		token: 'star',
		animation: 'pentagon'
	};

	// ── Graph node/link types ───────────────────────────────────────────────────

	interface GraphNode extends SimulationNodeDatum {
		id: string;
		label: string;
		kind: string;
		cluster: string;
		purpose: string;
		inDegree: number;
		outDegree: number;
		radius: number;
		/** Pinned by drag */
		fx?: number | null;
		fy?: number | null;
	}

	interface GraphLink extends SimulationLinkDatum<GraphNode> {
		source: string | GraphNode;
		target: string | GraphNode;
		type: string;
	}

	// ── Build graph data (Task 6.2) ─────────────────────────────────────────────

	/**
	 * Maps components.json + graph.json into d3 nodes and links.
	 * Deduplicates nodes that appear only in edges.
	 */
	function buildGraphData(comps: Component[], gd: GraphData) {
		// Build component lookup by name
		const compMap = new Map<string, Component>();
		const clusterByShortName = new Map<string, string>();
		const kindByShortName = new Map<string, string>();
		for (const c of comps) {
			compMap.set(c.name, c);
			const short = c.name.split('::').pop()!;
			clusterByShortName.set(short, c.cluster || 'Unknown');
			kindByShortName.set(short, c.kind);
		}

		// Collect all unique node IDs
		const nodeIds = new Set<string>();
		for (const c of comps) nodeIds.add(c.name);
		for (const e of gd.edges) {
			nodeIds.add(e.from);
			nodeIds.add(e.to);
		}

		// Count degrees
		const inDeg = new Map<string, number>();
		const outDeg = new Map<string, number>();
		for (const e of gd.edges) {
			outDeg.set(e.from, (outDeg.get(e.from) || 0) + 1);
			inDeg.set(e.to, (inDeg.get(e.to) || 0) + 1);
		}

		// Build nodes
		const nodes: GraphNode[] = [];
		for (const id of nodeIds) {
			const comp = compMap.get(id);
			const shortName = id.split('::').pop()!;
			const cluster = comp?.cluster || clusterByShortName.get(shortName) || inferCluster(id);
			const kind = comp?.kind || kindByShortName.get(shortName) || 'service';
			const totalDeg = (inDeg.get(id) || 0) + (outDeg.get(id) || 0);
			const radius = Math.max(10, Math.min(30, 8 + totalDeg * 1.5));

			nodes.push({
				id,
				label: shortName,
				kind,
				cluster,
				purpose: comp?.purpose || '',
				inDegree: inDeg.get(id) || 0,
				outDegree: outDeg.get(id) || 0,
				radius
			});
		}

		// Build links
		const links: GraphLink[] = gd.edges.map((e) => ({
			source: e.from,
			target: e.to,
			type: e.type
		}));

		return { nodes, links };
	}

	/** Infer cluster from naming conventions for orphan nodes */
	function inferCluster(id: string): string {
		const lower = id.toLowerCase();
		if (lower.includes('table') || lower.includes('dao') || lower.includes('migration'))
			return 'DataStores';
		if (lower.includes('screen') || lower.includes('view') || lower.includes('modal'))
			return 'DesignSystem';
		if (lower.includes('test') || lower.includes('flow')) return 'ReviewEngine';
		if (lower.includes('sync') || lower.includes('drift')) return 'SyncInfrastructure';
		if (lower.includes('provider') || lower.includes('service')) return 'Analytics';
		if (lower.includes('native') || lower.includes('plugin')) return 'NativeBridge';
		if (lower.includes('token') || lower.includes('color') || lower.includes('spacing'))
			return 'DesignTokens';
		if (lower.includes('anim') || lower.includes('spring') || lower.includes('curve'))
			return 'Motion';
		return 'Unknown';
	}

	// ── SVG shape path generators (Task 6.3) ────────────────────────────────────

	function shapePath(kind: string, r: number): string {
		const shape = KIND_SHAPES[kind] || 'circle';
		switch (shape) {
			case 'circle':
				return circleApprox(r);
			case 'diamond':
				return `M0,${-r} L${r},0 L0,${r} L${-r},0 Z`;
			case 'rect':
				return `M${-r},${-r * 0.7} L${r},${-r * 0.7} L${r},${r * 0.7} L${-r},${r * 0.7} Z`;
			case 'hexagon':
				return hexPath(r);
			case 'triangle':
				return `M0,${-r} L${r * 0.87},${r * 0.5} L${-r * 0.87},${r * 0.5} Z`;
			case 'roundedRect':
				return roundedRectPath(r);
			case 'octagon':
				return octPath(r);
			case 'star':
				return starPath(r, 5);
			case 'pentagon':
				return pentPath(r);
			default:
				return circleApprox(r);
		}
	}

	function circleApprox(r: number): string {
		// Use a proper circle path
		return `M0,${-r} A${r},${r} 0 1,1 0,${r} A${r},${r} 0 1,1 0,${-r} Z`;
	}

	function hexPath(r: number): string {
		const pts = [];
		for (let i = 0; i < 6; i++) {
			const angle = (Math.PI / 3) * i - Math.PI / 2;
			pts.push(`${r * Math.cos(angle)},${r * Math.sin(angle)}`);
		}
		return `M${pts.join('L')}Z`;
	}

	function octPath(r: number): string {
		const pts = [];
		for (let i = 0; i < 8; i++) {
			const angle = (Math.PI / 4) * i - Math.PI / 2;
			pts.push(`${r * Math.cos(angle)},${r * Math.sin(angle)}`);
		}
		return `M${pts.join('L')}Z`;
	}

	function pentPath(r: number): string {
		const pts = [];
		for (let i = 0; i < 5; i++) {
			const angle = ((2 * Math.PI) / 5) * i - Math.PI / 2;
			pts.push(`${r * Math.cos(angle)},${r * Math.sin(angle)}`);
		}
		return `M${pts.join('L')}Z`;
	}

	function starPath(r: number, points: number): string {
		const pts = [];
		const inner = r * 0.45;
		for (let i = 0; i < points * 2; i++) {
			const angle = (Math.PI / points) * i - Math.PI / 2;
			const rad = i % 2 === 0 ? r : inner;
			pts.push(`${rad * Math.cos(angle)},${rad * Math.sin(angle)}`);
		}
		return `M${pts.join('L')}Z`;
	}

	function roundedRectPath(r: number): string {
		const w = r;
		const h = r * 0.7;
		const cr = r * 0.25;
		return `M${-w + cr},${-h} L${w - cr},${-h} Q${w},${-h} ${w},${-h + cr} L${w},${h - cr} Q${w},${h} ${w - cr},${h} L${-w + cr},${h} Q${-w},${h} ${-w},${h - cr} L${-w},${-h + cr} Q${-w},${-h} ${-w + cr},${-h} Z`;
	}

	// ── Reactive state (Svelte 5 runes) ─────────────────────────────────────────

	let svgEl: SVGSVGElement | undefined = $state();
	let containerEl: HTMLDivElement | undefined = $state();
	let width = $state(800);
	let height = $state(600);

	// Filter state (Tasks 6.6, 6.7)
	let allClusters = $state<string[]>([]);
	let enabledClusters = $state<Set<string>>(new Set());
	let enabledEdgeTypes = $state<Set<string>>(new Set(ALL_EDGE_TYPES));

	// Interaction state (Tasks 6.5, 6.8, 6.9)
	let selectedNodeId = $state<string | null>(null);
	let blastDirectIds = $state<Set<string>>(new Set());
	let blastTransitiveIds = $state<Set<string>>(new Set());

	// Cycle overlay (Task 6.10)
	let showCycles = $state(false);
	let hasCycles = $state(false);
	let cycleEdgeSet = $state<Set<string>>(new Set());

	// Legend (Task 6.11)
	let showLegend = $state(false);

	// Mobile layout (Task 6.12)
	let isMobile = $state(false);
	let showFilters = $state(false);
	let showDetail = $state(false);

	// Simulation positions — mutated by d3, read by Svelte
	let simNodes = $state<GraphNode[]>([]);
	let simLinks = $state<GraphLink[]>([]);

	// Transform state for zoom/pan
	let transform = $state({ x: 0, y: 0, k: 1 });

	// ── Derived state ───────────────────────────────────────────────────────────

	/** Full graph data from props */
	let fullGraph = $derived(buildGraphData(components, graphData));

	/** Filtered nodes based on enabled clusters (Task 6.6) */
	let filteredNodes = $derived.by(() => {
		return fullGraph.nodes.filter((n) => enabledClusters.has(n.cluster));
	});

	/** Filtered links based on enabled clusters + edge types (Task 6.7) */
	let filteredLinks = $derived.by(() => {
		const nodeSet = new Set(filteredNodes.map((n) => n.id));
		return fullGraph.links.filter((l) => {
			const srcId = typeof l.source === 'string' ? l.source : l.source.id;
			const tgtId = typeof l.target === 'string' ? l.target : l.target.id;
			return nodeSet.has(srcId) && nodeSet.has(tgtId) && enabledEdgeTypes.has(l.type);
		});
	});

	/** Selected node data for detail panel (Task 6.9) */
	let selectedNode = $derived.by(() => {
		if (!selectedNodeId) return null;
		return simNodes.find((n) => n.id === selectedNodeId) || null;
	});

	let selectedComponent = $derived.by(() => {
		if (!selectedNodeId) return null;
		return components.find((c) => c.name === selectedNodeId) || null;
	});

	/** Upstream nodes (components this depends on) */
	let upstreamIds = $derived.by(() => {
		if (!selectedNodeId) return [];
		return fullGraph.links
			.filter((l) => {
				const srcId = typeof l.source === 'string' ? l.source : l.source.id;
				return srcId === selectedNodeId;
			})
			.map((l) => (typeof l.target === 'string' ? l.target : l.target.id));
	});

	/** Downstream nodes (components that depend on this) */
	let downstreamIds = $derived.by(() => {
		if (!selectedNodeId) return [];
		return fullGraph.links
			.filter((l) => {
				const tgtId = typeof l.target === 'string' ? l.target : l.target.id;
				return tgtId === selectedNodeId;
			})
			.map((l) => (typeof l.source === 'string' ? l.source : l.source.id));
	});

	/** Whether a node should be dimmed (blast radius active but node not affected) */
	function nodeOpacity(nodeId: string): number {
		if (!selectedNodeId) return 1;
		if (nodeId === selectedNodeId) return 1;
		if (blastDirectIds.has(nodeId)) return 1;
		if (blastTransitiveIds.has(nodeId)) return 0.8;
		return 0.15;
	}

	/** Get glow filter for a node in blast radius mode */
	function nodeGlow(nodeId: string): string {
		if (!selectedNodeId) return '';
		if (nodeId === selectedNodeId) return 'url(#glow-white)';
		if (blastDirectIds.has(nodeId)) return 'url(#glow-red)';
		if (blastTransitiveIds.has(nodeId)) return 'url(#glow-orange)';
		return '';
	}

	/** Edge opacity during blast radius */
	function edgeOpacity(srcId: string, tgtId: string): number {
		if (!selectedNodeId) return 0.6;
		const affected = new Set([selectedNodeId, ...blastDirectIds, ...blastTransitiveIds]);
		if (affected.has(srcId) && affected.has(tgtId)) return 0.9;
		return 0.08;
	}

	/** Whether an edge is part of a cycle */
	function isCycleEdge(srcId: string, tgtId: string): boolean {
		if (!showCycles) return false;
		return cycleEdgeSet.has(`${srcId}→${tgtId}`);
	}

	// ── Blast radius computation (Task 6.8) ─────────────────────────────────────

	function computeBlastRadius(nodeId: string) {
		const direct = new Set<string>();
		const transitive = new Set<string>();

		// Direct: components with breaks_if pointing at this node
		for (const edge of fullGraph.links) {
			const srcId = typeof edge.source === 'string' ? edge.source : edge.source.id;
			const tgtId = typeof edge.target === 'string' ? edge.target : edge.target.id;
			if (tgtId === nodeId && edge.type === 'breaks_if') {
				direct.add(srcId);
			}
		}

		// Transitive: BFS downstream from the selected node through all edge types
		const visited = new Set<string>([nodeId]);
		const queue = [nodeId];

		// Build adjacency list (source -> targets)
		const adj = new Map<string, string[]>();
		for (const edge of fullGraph.links) {
			const srcId = typeof edge.source === 'string' ? edge.source : edge.source.id;
			const tgtId = typeof edge.target === 'string' ? edge.target : edge.target.id;
			if (!adj.has(srcId)) adj.set(srcId, []);
			adj.get(srcId)!.push(tgtId);
		}

		while (queue.length > 0) {
			const current = queue.shift()!;
			const neighbors = adj.get(current) || [];
			for (const n of neighbors) {
				if (!visited.has(n)) {
					visited.add(n);
					if (!direct.has(n)) {
						transitive.add(n);
					}
					queue.push(n);
				}
			}
		}

		// Remove the node itself from transitive
		transitive.delete(nodeId);

		blastDirectIds = direct;
		blastTransitiveIds = transitive;
	}

	// ── Cycle detection (Task 6.10) ─────────────────────────────────────────────

	function detectCycles() {
		if (graphData.cycles && graphData.cycles.length > 0) {
			hasCycles = true;
			const edgeSet = new Set<string>();
			for (const cycle of graphData.cycles) {
				for (let i = 0; i < cycle.length; i++) {
					const next = (i + 1) % cycle.length;
					edgeSet.add(`${cycle[i]}→${cycle[next]}`);
				}
			}
			cycleEdgeSet = edgeSet;
			return;
		}

		// Client-side cycle detection via DFS (Tarjan-like)
		const adj = new Map<string, string[]>();
		for (const edge of fullGraph.links) {
			const srcId = typeof edge.source === 'string' ? edge.source : edge.source.id;
			const tgtId = typeof edge.target === 'string' ? edge.target : edge.target.id;
			if (!adj.has(srcId)) adj.set(srcId, []);
			adj.get(srcId)!.push(tgtId);
		}

		const WHITE = 0,
			GRAY = 1,
			BLACK = 2;
		const color = new Map<string, number>();
		const parent = new Map<string, string | null>();
		const foundCycleEdges = new Set<string>();

		for (const node of fullGraph.nodes) {
			color.set(node.id, WHITE);
		}

		function dfs(u: string) {
			color.set(u, GRAY);
			for (const v of adj.get(u) || []) {
				if (color.get(v) === GRAY) {
					// Back edge = cycle
					foundCycleEdges.add(`${u}→${v}`);
				} else if (color.get(v) === WHITE) {
					parent.set(v, u);
					dfs(v);
				}
			}
			color.set(u, BLACK);
		}

		for (const node of fullGraph.nodes) {
			if (color.get(node.id) === WHITE) {
				dfs(node.id);
			}
		}

		hasCycles = foundCycleEdges.size > 0;
		cycleEdgeSet = foundCycleEdges;
	}

	// ── Node click handler ──────────────────────────────────────────────────────

	function handleNodeClick(nodeId: string) {
		if (selectedNodeId === nodeId) {
			clearSelection();
			return;
		}
		selectedNodeId = nodeId;
		computeBlastRadius(nodeId);
		if (isMobile) showDetail = true;
	}

	function clearSelection() {
		selectedNodeId = null;
		blastDirectIds = new Set();
		blastTransitiveIds = new Set();
		if (isMobile) showDetail = false;
	}

	function handleBackgroundClick() {
		clearSelection();
	}

	// ── Short label for display ─────────────────────────────────────────────────

	function shortLabel(id: string): string {
		const parts = id.split('::');
		return parts[parts.length - 1];
	}

	/** Cluster slug for browse link */
	function clusterSlug(cluster: string): string {
		return cluster.replace(/([a-z])([A-Z])/g, '$1-$2').toLowerCase();
	}

	function componentSlug(name: string): string {
		const short = name.split('::').pop()!;
		return short
			.replace(/([a-z])([A-Z])/g, '$1-$2')
			.replace(/_/g, '-')
			.toLowerCase();
	}

	// ── Simulation + effects ────────────────────────────────────────────────────

	let simulation: ReturnType<typeof forceSimulation<GraphNode>> | null = null;
	let zoomBehavior: ZoomBehavior<SVGSVGElement, unknown> | null = null;

	// Initialize clusters on first data load
	$effect(() => {
		const clusters = [...new Set(fullGraph.nodes.map((n) => n.cluster))].sort();
		allClusters = clusters;
		enabledClusters = new Set(clusters);
		detectCycles();
	});

	// Resize observer
	$effect(() => {
		if (!containerEl) return;

		const ro = new ResizeObserver((entries) => {
			for (const entry of entries) {
				width = entry.contentRect.width;
				height = entry.contentRect.height;
				isMobile = width < 768;
			}
		});
		ro.observe(containerEl);

		return () => ro.disconnect();
	});

	// Simulation lifecycle
	$effect(() => {
		if (!svgEl || filteredNodes.length === 0) return;

		// Deep copy nodes to avoid mutating derived state
		const nodesCopy: GraphNode[] = filteredNodes.map((n) => ({ ...n }));
		const linksCopy: GraphLink[] = filteredLinks.map((l) => ({
			source: typeof l.source === 'string' ? l.source : l.source.id,
			target: typeof l.target === 'string' ? l.target : l.target.id,
			type: l.type
		}));

		simulation = forceSimulation<GraphNode>(nodesCopy)
			.force(
				'link',
				forceLink<GraphNode, GraphLink>(linksCopy)
					.id((d) => d.id)
					.distance(80)
			)
			.force('charge', forceManyBody().strength(-200))
			.force('center', forceCenter(width / 2, height / 2))
			.force(
				'collide',
				forceCollide<GraphNode>().radius((d) => d.radius + 4)
			)
			.alphaDecay(0.02)
			.on('tick', () => {
				simNodes = [...nodesCopy];
				simLinks = [...linksCopy];
			});

		// Setup zoom
		const svgSelection = select(svgEl);
		zoomBehavior = d3Zoom<SVGSVGElement, unknown>()
			.scaleExtent([0.1, 5])
			.on('zoom', (event) => {
				transform = {
					x: event.transform.x,
					y: event.transform.y,
					k: event.transform.k
				};
			});

		svgSelection.call(zoomBehavior).on('dblclick.zoom', null);

		return () => {
			simulation?.stop();
			simulation = null;
		};
	});

	// Setup drag behavior on nodes
	$effect(() => {
		if (!svgEl || simNodes.length === 0 || !simulation) return;

		const svgSelection = select(svgEl);
		const nodeEls = svgSelection.selectAll<SVGGElement, GraphNode>('.graph-node');

		const dragBehavior = d3Drag<SVGGElement, GraphNode>()
			.on('start', (event, d) => {
				if (!event.active) simulation!.alphaTarget(0.3).restart();
				d.fx = d.x;
				d.fy = d.y;
			})
			.on('drag', (event, d) => {
				d.fx = event.x;
				d.fy = event.y;
			})
			.on('end', (event, d) => {
				if (!event.active) simulation!.alphaTarget(0);
				// Keep pinned on drag end
			});

		nodeEls.data(simNodes, (d: GraphNode) => d.id).call(dragBehavior);
	});

	// ── Filter toggles ──────────────────────────────────────────────────────────

	function toggleCluster(cluster: string) {
		const next = new Set(enabledClusters);
		if (next.has(cluster)) next.delete(cluster);
		else next.add(cluster);
		enabledClusters = next;
	}

	function toggleAllClusters() {
		if (enabledClusters.size === allClusters.length) {
			enabledClusters = new Set();
		} else {
			enabledClusters = new Set(allClusters);
		}
	}

	function toggleEdgeType(t: string) {
		const next = new Set(enabledEdgeTypes);
		if (next.has(t)) next.delete(t);
		else next.add(t);
		enabledEdgeTypes = next;
	}

	function toggleAllEdgeTypes() {
		if (enabledEdgeTypes.size === ALL_EDGE_TYPES.length) {
			enabledEdgeTypes = new Set();
		} else {
			enabledEdgeTypes = new Set(ALL_EDGE_TYPES);
		}
	}

	// ── Helpers for link coordinates ────────────────────────────────────────────

	function linkSourceX(l: GraphLink): number {
		return typeof l.source === 'string' ? 0 : (l.source.x ?? 0);
	}
	function linkSourceY(l: GraphLink): number {
		return typeof l.source === 'string' ? 0 : (l.source.y ?? 0);
	}
	function linkTargetX(l: GraphLink): number {
		return typeof l.target === 'string' ? 0 : (l.target.x ?? 0);
	}
	function linkTargetY(l: GraphLink): number {
		return typeof l.target === 'string' ? 0 : (l.target.y ?? 0);
	}
	function linkSourceId(l: GraphLink): string {
		return typeof l.source === 'string' ? l.source : l.source.id;
	}
	function linkTargetId(l: GraphLink): string {
		return typeof l.target === 'string' ? l.target : l.target.id;
	}
</script>

<!-- ── Layout ──────────────────────────────────────────────────────────────── -->

<div class="graph-layout" class:mobile={isMobile}>
	<!-- Sidebar (desktop) / hidden on mobile -->
	{#if !isMobile}
		<aside class="graph-sidebar">
			<!-- Legend (Task 6.11) -->
			<button
				class="sidebar-toggle"
				onclick={() => (showLegend = !showLegend)}
				aria-expanded={showLegend}
			>
				<span>Legend</span>
				<span class="toggle-icon" class:open={showLegend}>&#9660;</span>
			</button>
			{#if showLegend}
				<div class="legend-panel">
					<h4>Clusters</h4>
					<div class="legend-items">
						{#each allClusters as cluster}
							<div class="legend-item">
								<span
									class="legend-swatch"
									style="background:{CLUSTER_COLORS[cluster] || '#71717a'}"
								></span>
								<span class="legend-label">{cluster}</span>
							</div>
						{/each}
					</div>

					<h4>Kinds</h4>
					<div class="legend-items">
						{#each Object.entries(KIND_SHAPES) as [kind, shape]}
							<div class="legend-item">
								<svg width="20" height="20" viewBox="-12 -12 24 24">
									<path d={shapePath(kind, 9)} fill="#a1a1aa" stroke="none" />
								</svg>
								<span class="legend-label">{kind}</span>
							</div>
						{/each}
					</div>

					<h4>Edge Types</h4>
					<div class="legend-items">
						{#each Object.entries(EDGE_STYLES) as [type, style]}
							<div class="legend-item">
								<svg width="32" height="12" viewBox="0 0 32 12">
									<line
										x1="0"
										y1="6"
										x2="32"
										y2="6"
										stroke={style.color}
										stroke-width="2"
										stroke-dasharray={style.dash}
									/>
								</svg>
								<span class="legend-label">{style.label}</span>
							</div>
						{/each}
					</div>
				</div>
			{/if}

			<!-- Cluster filters (Task 6.6) -->
			<button
				class="sidebar-toggle"
				onclick={() => (showFilters = !showFilters)}
				aria-expanded={showFilters}
			>
				<span>Filters</span>
				<span class="toggle-icon" class:open={showFilters}>&#9660;</span>
			</button>
			{#if showFilters}
				<div class="filter-panel">
					<h4>Clusters</h4>
					<button class="filter-toggle-all" onclick={toggleAllClusters}>
						{enabledClusters.size === allClusters.length ? 'Deselect All' : 'Select All'}
					</button>
					{#each allClusters as cluster}
						<label class="filter-checkbox">
							<input
								type="checkbox"
								checked={enabledClusters.has(cluster)}
								onchange={() => toggleCluster(cluster)}
							/>
							<span
								class="filter-swatch"
								style="background:{CLUSTER_COLORS[cluster] || '#71717a'}"
							></span>
							<span>{cluster}</span>
						</label>
					{/each}

					<h4 class="mt-edge">Edge Types</h4>
					<button class="filter-toggle-all" onclick={toggleAllEdgeTypes}>
						{enabledEdgeTypes.size === ALL_EDGE_TYPES.length ? 'Deselect All' : 'Select All'}
					</button>
					{#each ALL_EDGE_TYPES as etype}
						<label class="filter-checkbox">
							<input
								type="checkbox"
								checked={enabledEdgeTypes.has(etype)}
								onchange={() => toggleEdgeType(etype)}
							/>
							<svg width="24" height="12" viewBox="0 0 24 12" class="filter-edge-swatch">
								<line
									x1="0"
									y1="6"
									x2="24"
									y2="6"
									stroke={EDGE_STYLES[etype]?.color || '#71717a'}
									stroke-width="2"
									stroke-dasharray={EDGE_STYLES[etype]?.dash || ''}
								/>
							</svg>
							<span>{EDGE_STYLES[etype]?.label || etype}</span>
						</label>
					{/each}
				</div>
			{/if}

			<!-- Cycle toggle (Task 6.10) -->
			{#if hasCycles}
				<button
					class="sidebar-toggle cycle-toggle"
					class:active={showCycles}
					onclick={() => (showCycles = !showCycles)}
				>
					<span>Show Cycles</span>
					<span class="cycle-badge">{cycleEdgeSet.size}</span>
				</button>
			{/if}

			<!-- Detail panel (Task 6.9 — desktop) -->
			{#if selectedNode}
				<div class="detail-panel">
					<div class="detail-header">
						<h3>{selectedNode.label}</h3>
						<button class="detail-close" onclick={clearSelection} aria-label="Close detail">
							&#10005;
						</button>
					</div>
					<div class="detail-meta">
						<span
							class="detail-badge"
							style="background:{CLUSTER_COLORS[selectedNode.cluster] || '#71717a'}"
						>
							{selectedNode.cluster}
						</span>
						<span class="detail-kind">{selectedNode.kind}</span>
					</div>
					{#if selectedNode.purpose}
						<p class="detail-purpose">{selectedNode.purpose}</p>
					{/if}

					{#if upstreamIds.length > 0}
						<h4>Depends on ({upstreamIds.length})</h4>
						<ul class="detail-list">
							{#each upstreamIds as uid}
								<li>
									<button class="detail-link" onclick={() => handleNodeClick(uid)}>
										{shortLabel(uid)}
									</button>
								</li>
							{/each}
						</ul>
					{/if}

					{#if downstreamIds.length > 0}
						<h4>Depended on by ({downstreamIds.length})</h4>
						<ul class="detail-list">
							{#each downstreamIds as did}
								<li>
									<button class="detail-link" onclick={() => handleNodeClick(did)}>
										{shortLabel(did)}
									</button>
								</li>
							{/each}
						</ul>
					{/if}

					{#if selectedComponent}
						<a
							href="/browse/{clusterSlug(selectedNode.cluster)}/{componentSlug(selectedNode.id)}"
							class="detail-browse-link"
						>
							View in Browse &rarr;
						</a>
					{/if}
				</div>
			{/if}
		</aside>
	{/if}

	<!-- Graph canvas -->
	<div class="graph-canvas" bind:this={containerEl}>
		<!-- svelte-ignore a11y_no_static_element_interactions -->
		<svg
			bind:this={svgEl}
			{width}
			{height}
			class="graph-svg"
			onpointerdown={(e) => {
				if ((e.target as Element).classList.contains('graph-svg')) handleBackgroundClick();
			}}
		>
			<!-- Defs: arrow markers, glow filters -->
			<defs>
				{#each Object.entries(EDGE_STYLES) as [type, style]}
					<marker
						id="arrow-{type}"
						viewBox="0 0 10 10"
						refX="10"
						refY="5"
						markerWidth="6"
						markerHeight="6"
						orient="auto-start-reverse"
					>
						<path d="M0,0 L10,5 L0,10 Z" fill={style.color} />
					</marker>
				{/each}

				<!-- Glow filters for blast radius (Task 6.8) -->
				<filter id="glow-white" x="-50%" y="-50%" width="200%" height="200%">
					<feGaussianBlur stdDeviation="4" result="blur" />
					<feFlood flood-color="#ffffff" flood-opacity="0.8" />
					<feComposite in2="blur" operator="in" />
					<feMerge>
						<feMergeNode />
						<feMergeNode in="SourceGraphic" />
					</feMerge>
				</filter>
				<filter id="glow-red" x="-50%" y="-50%" width="200%" height="200%">
					<feGaussianBlur stdDeviation="4" result="blur" />
					<feFlood flood-color="#ef4444" flood-opacity="0.7" />
					<feComposite in2="blur" operator="in" />
					<feMerge>
						<feMergeNode />
						<feMergeNode in="SourceGraphic" />
					</feMerge>
				</filter>
				<filter id="glow-orange" x="-50%" y="-50%" width="200%" height="200%">
					<feGaussianBlur stdDeviation="3" result="blur" />
					<feFlood flood-color="#f97316" flood-opacity="0.5" />
					<feComposite in2="blur" operator="in" />
					<feMerge>
						<feMergeNode />
						<feMergeNode in="SourceGraphic" />
					</feMerge>
				</filter>

				<!-- Cycle pulse animation -->
				{#if showCycles}
					<filter id="cycle-pulse" x="-50%" y="-50%" width="200%" height="200%">
						<feGaussianBlur stdDeviation="2" result="blur">
							<animate
								attributeName="stdDeviation"
								values="1;4;1"
								dur="1.5s"
								repeatCount="indefinite"
							/>
						</feGaussianBlur>
						<feFlood flood-color="#f59e0b" flood-opacity="0.9" />
						<feComposite in2="blur" operator="in" />
						<feMerge>
							<feMergeNode />
							<feMergeNode in="SourceGraphic" />
						</feMerge>
					</filter>
				{/if}
			</defs>

			<!-- Zoom/pan group -->
			<g transform="translate({transform.x},{transform.y}) scale({transform.k})">
				<!-- Edges (Task 6.4) -->
				{#each simLinks as link (linkSourceId(link) + '→' + linkTargetId(link) + ':' + link.type)}
					{@const srcId = linkSourceId(link)}
					{@const tgtId = linkTargetId(link)}
					{@const style = EDGE_STYLES[link.type] || { dash: '', color: '#3f3f46', label: link.type }}
					<line
						x1={linkSourceX(link)}
						y1={linkSourceY(link)}
						x2={linkTargetX(link)}
						y2={linkTargetY(link)}
						stroke={isCycleEdge(srcId, tgtId) && showCycles ? '#f59e0b' : style.color}
						stroke-width={link.type === 'breaks_if' ? 2.5 : 1.5}
						stroke-dasharray={style.dash}
						opacity={edgeOpacity(srcId, tgtId)}
						marker-end="url(#arrow-{link.type})"
						filter={isCycleEdge(srcId, tgtId) && showCycles ? 'url(#cycle-pulse)' : ''}
						class="graph-edge"
					/>
				{/each}

				<!-- Nodes (Task 6.3) -->
				{#each simNodes as node (node.id)}
					{@const clr = CLUSTER_COLORS[node.cluster] || '#71717a'}
					<!-- svelte-ignore a11y_no_static_element_interactions -->
					<g
						class="graph-node"
						transform="translate({node.x ?? 0},{node.y ?? 0})"
						opacity={nodeOpacity(node.id)}
						filter={nodeGlow(node.id)}
						onclick={(e) => {
							e.stopPropagation();
							handleNodeClick(node.id);
						}}
						onkeydown={(e) => {
							if (e.key === 'Enter' || e.key === ' ') handleNodeClick(node.id);
						}}
						role="button"
						tabindex="0"
						aria-label="{node.label} ({node.kind}, {node.cluster})"
						style="cursor:pointer"
					>
						<!-- Touch target (invisible, 44px minimum) -->
						<circle r={Math.max(22, node.radius)} fill="transparent" class="touch-target" />

						<!-- Shape -->
						<path
							d={shapePath(node.kind, node.radius)}
							fill={clr}
							fill-opacity="0.25"
							stroke={clr}
							stroke-width={selectedNodeId === node.id ? 3 : 1.5}
						/>

						<!-- Label -->
						<text
							y={node.radius + 14}
							text-anchor="middle"
							fill="#a1a1aa"
							font-size="10"
							class="node-label"
						>
							{node.label}
						</text>
					</g>
				{/each}
			</g>
		</svg>

		<!-- Stats overlay -->
		<div class="graph-stats">
			{filteredNodes.length} nodes &middot; {filteredLinks.length} edges
		</div>
	</div>

	<!-- Mobile bottom drawer (Task 6.12) -->
	{#if isMobile}
		<!-- Mobile toolbar -->
		<div class="mobile-toolbar">
			<button
				class="mobile-btn"
				onclick={() => {
					showFilters = !showFilters;
					showDetail = false;
					showLegend = false;
				}}
				aria-label="Toggle filters"
			>
				<svg width="20" height="20" viewBox="0 0 20 20" fill="currentColor">
					<path
						d="M2 5a1 1 0 011-1h14a1 1 0 110 2H3a1 1 0 01-1-1zm3 5a1 1 0 011-1h8a1 1 0 110 2H6a1 1 0 01-1-1zm4 5a1 1 0 011-1h0a1 1 0 110 2h0a1 1 0 01-1-1z"
					/>
				</svg>
				<span>Filters</span>
			</button>
			<button
				class="mobile-btn"
				onclick={() => {
					showLegend = !showLegend;
					showFilters = false;
					showDetail = false;
				}}
				aria-label="Toggle legend"
			>
				<svg width="20" height="20" viewBox="0 0 20 20" fill="currentColor">
					<path
						d="M4 4a2 2 0 012-2h8a2 2 0 012 2v12a2 2 0 01-2 2H6a2 2 0 01-2-2V4zm2 0v12h8V4H6z"
					/>
				</svg>
				<span>Legend</span>
			</button>
			{#if hasCycles}
				<button
					class="mobile-btn"
					class:active={showCycles}
					onclick={() => (showCycles = !showCycles)}
					aria-label="Toggle cycles"
				>
					<svg width="20" height="20" viewBox="0 0 20 20" fill="currentColor">
						<path
							d="M10 18a8 8 0 100-16 8 8 0 000 16zm1-11a1 1 0 10-2 0v3.586L7.707 11.707a1 1 0 01-1.414-1.414l2-2A1 1 0 019 8V7z"
						/>
					</svg>
					<span>Cycles</span>
				</button>
			{/if}
		</div>

		<!-- Mobile bottom sheet -->
		{#if showFilters || showLegend || showDetail}
			<div class="mobile-sheet">
				<div class="mobile-sheet-handle"></div>

				{#if showFilters}
					<div class="mobile-sheet-content">
						<h3>Cluster Filters</h3>
						<button class="filter-toggle-all" onclick={toggleAllClusters}>
							{enabledClusters.size === allClusters.length ? 'Deselect All' : 'Select All'}
						</button>
						<div class="mobile-filter-grid">
							{#each allClusters as cluster}
								<label class="filter-checkbox">
									<input
										type="checkbox"
										checked={enabledClusters.has(cluster)}
										onchange={() => toggleCluster(cluster)}
									/>
									<span
										class="filter-swatch"
										style="background:{CLUSTER_COLORS[cluster] || '#71717a'}"
									></span>
									<span>{cluster}</span>
								</label>
							{/each}
						</div>

						<h3 class="mt-edge">Edge Types</h3>
						<button class="filter-toggle-all" onclick={toggleAllEdgeTypes}>
							{enabledEdgeTypes.size === ALL_EDGE_TYPES.length ? 'Deselect All' : 'Select All'}
						</button>
						<div class="mobile-filter-grid">
							{#each ALL_EDGE_TYPES as etype}
								<label class="filter-checkbox">
									<input
										type="checkbox"
										checked={enabledEdgeTypes.has(etype)}
										onchange={() => toggleEdgeType(etype)}
									/>
									<span>{EDGE_STYLES[etype]?.label || etype}</span>
								</label>
							{/each}
						</div>
					</div>
				{/if}

				{#if showLegend}
					<div class="mobile-sheet-content">
						<h3>Legend</h3>
						<h4>Clusters</h4>
						<div class="legend-items mobile-legend-grid">
							{#each allClusters as cluster}
								<div class="legend-item">
									<span
										class="legend-swatch"
										style="background:{CLUSTER_COLORS[cluster] || '#71717a'}"
									></span>
									<span class="legend-label">{cluster}</span>
								</div>
							{/each}
						</div>
						<h4>Kinds</h4>
						<div class="legend-items mobile-legend-grid">
							{#each Object.entries(KIND_SHAPES) as [kind]}
								<div class="legend-item">
									<svg width="20" height="20" viewBox="-12 -12 24 24">
										<path d={shapePath(kind, 9)} fill="#a1a1aa" stroke="none" />
									</svg>
									<span class="legend-label">{kind}</span>
								</div>
							{/each}
						</div>
						<h4>Edge Types</h4>
						<div class="legend-items mobile-legend-grid">
							{#each Object.entries(EDGE_STYLES) as [, style]}
								<div class="legend-item">
									<svg width="28" height="12" viewBox="0 0 28 12">
										<line
											x1="0"
											y1="6"
											x2="28"
											y2="6"
											stroke={style.color}
											stroke-width="2"
											stroke-dasharray={style.dash}
										/>
									</svg>
									<span class="legend-label">{style.label}</span>
								</div>
							{/each}
						</div>
					</div>
				{/if}

				{#if showDetail && selectedNode}
					<div class="mobile-sheet-content">
						<div class="detail-header">
							<h3>{selectedNode.label}</h3>
							<button class="detail-close" onclick={clearSelection} aria-label="Close">
								&#10005;
							</button>
						</div>
						<div class="detail-meta">
							<span
								class="detail-badge"
								style="background:{CLUSTER_COLORS[selectedNode.cluster] || '#71717a'}"
							>
								{selectedNode.cluster}
							</span>
							<span class="detail-kind">{selectedNode.kind}</span>
						</div>
						{#if selectedNode.purpose}
							<p class="detail-purpose">{selectedNode.purpose}</p>
						{/if}
						{#if upstreamIds.length > 0}
							<h4>Depends on ({upstreamIds.length})</h4>
							<ul class="detail-list">
								{#each upstreamIds as uid}
									<li>
										<button class="detail-link" onclick={() => handleNodeClick(uid)}>
											{shortLabel(uid)}
										</button>
									</li>
								{/each}
							</ul>
						{/if}
						{#if downstreamIds.length > 0}
							<h4>Depended on by ({downstreamIds.length})</h4>
							<ul class="detail-list">
								{#each downstreamIds as did}
									<li>
										<button class="detail-link" onclick={() => handleNodeClick(did)}>
											{shortLabel(did)}
										</button>
									</li>
								{/each}
							</ul>
						{/if}
						{#if selectedComponent}
							<a
								href="/browse/{clusterSlug(selectedNode.cluster)}/{componentSlug(selectedNode.id)}"
								class="detail-browse-link"
							>
								View in Browse &rarr;
							</a>
						{/if}
					</div>
				{/if}
			</div>
		{/if}
	{/if}
</div>

<!-- ── Styles ──────────────────────────────────────────────────────────────── -->

<style>
	/* Layout container */
	.graph-layout {
		display: flex;
		width: 100%;
		height: calc(100dvh - var(--nav-height, 3.5rem));
		overflow: hidden;
		position: relative;
		background: var(--color-surface-primary, #09090b);
	}

	.graph-layout.mobile {
		flex-direction: column;
	}

	/* Sidebar (desktop) */
	.graph-sidebar {
		width: 280px;
		min-width: 280px;
		background: var(--color-surface-secondary, #18181b);
		border-right: 1px solid var(--color-border-default, #27272a);
		overflow-y: auto;
		display: flex;
		flex-direction: column;
		gap: 0;
	}

	.sidebar-toggle {
		display: flex;
		align-items: center;
		justify-content: space-between;
		width: 100%;
		padding: 12px 16px;
		background: transparent;
		border: none;
		border-bottom: 1px solid var(--color-border-default, #27272a);
		color: var(--color-text-primary, #fafafa);
		font-size: 14px;
		font-weight: 600;
		cursor: pointer;
		min-height: 44px;
		min-width: 44px;
	}

	.sidebar-toggle:hover {
		background: var(--color-surface-tertiary, #27272a);
	}

	.toggle-icon {
		font-size: 10px;
		transition: transform 0.2s ease;
		color: var(--color-text-muted, #71717a);
	}

	.toggle-icon.open {
		transform: rotate(180deg);
	}

	/* Legend panel */
	.legend-panel {
		padding: 12px 16px;
		border-bottom: 1px solid var(--color-border-default, #27272a);
	}

	.legend-panel h4,
	.filter-panel h4,
	.mobile-sheet-content h4 {
		color: var(--color-text-secondary, #a1a1aa);
		font-size: 11px;
		font-weight: 600;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		margin: 12px 0 6px;
	}

	.legend-panel h4:first-child {
		margin-top: 0;
	}

	.legend-items {
		display: flex;
		flex-direction: column;
		gap: 4px;
	}

	.legend-item {
		display: flex;
		align-items: center;
		gap: 8px;
	}

	.legend-swatch {
		width: 12px;
		height: 12px;
		border-radius: 3px;
		flex-shrink: 0;
	}

	.legend-label {
		font-size: 12px;
		color: var(--color-text-secondary, #a1a1aa);
	}

	/* Filter panel */
	.filter-panel {
		padding: 12px 16px;
		border-bottom: 1px solid var(--color-border-default, #27272a);
	}

	.filter-toggle-all {
		font-size: 11px;
		color: var(--color-accent, #6366f1);
		background: transparent;
		border: none;
		cursor: pointer;
		padding: 4px 0;
		min-height: 32px;
		min-width: auto;
	}

	.filter-toggle-all:hover {
		color: var(--color-accent-hover, #818cf8);
	}

	.filter-checkbox {
		display: flex;
		align-items: center;
		gap: 8px;
		font-size: 13px;
		color: var(--color-text-primary, #fafafa);
		cursor: pointer;
		padding: 4px 0;
		min-height: 36px;
	}

	.filter-checkbox input[type='checkbox'] {
		width: 16px;
		height: 16px;
		min-height: 16px;
		min-width: 16px;
		accent-color: var(--color-accent, #6366f1);
		cursor: pointer;
	}

	.filter-swatch {
		width: 10px;
		height: 10px;
		border-radius: 2px;
		flex-shrink: 0;
	}

	.filter-edge-swatch {
		flex-shrink: 0;
	}

	.mt-edge {
		margin-top: 16px !important;
	}

	/* Cycle toggle */
	.cycle-toggle {
		color: var(--color-warning, #eab308) !important;
	}

	.cycle-toggle.active {
		background: rgba(234, 179, 8, 0.1);
	}

	.cycle-badge {
		background: var(--color-warning, #eab308);
		color: #09090b;
		font-size: 10px;
		font-weight: 700;
		padding: 2px 6px;
		border-radius: 8px;
	}

	/* Detail panel */
	.detail-panel {
		padding: 16px;
		border-top: 1px solid var(--color-border-default, #27272a);
	}

	.detail-header {
		display: flex;
		justify-content: space-between;
		align-items: flex-start;
	}

	.detail-header h3 {
		font-size: 16px;
		font-weight: 700;
		color: var(--color-text-primary, #fafafa);
		word-break: break-word;
		margin: 0;
	}

	.detail-close {
		background: transparent;
		border: none;
		color: var(--color-text-muted, #71717a);
		font-size: 18px;
		cursor: pointer;
		min-height: 44px;
		min-width: 44px;
		display: flex;
		align-items: center;
		justify-content: center;
	}

	.detail-close:hover {
		color: var(--color-text-primary, #fafafa);
	}

	.detail-meta {
		display: flex;
		align-items: center;
		gap: 8px;
		margin-top: 8px;
	}

	.detail-badge {
		font-size: 11px;
		font-weight: 600;
		padding: 2px 8px;
		border-radius: 4px;
		color: #fff;
	}

	.detail-kind {
		font-size: 12px;
		color: var(--color-text-muted, #71717a);
		text-transform: capitalize;
	}

	.detail-purpose {
		font-size: 13px;
		color: var(--color-text-secondary, #a1a1aa);
		margin-top: 8px;
		line-height: 1.4;
	}

	.detail-panel h4 {
		color: var(--color-text-secondary, #a1a1aa);
		font-size: 12px;
		font-weight: 600;
		margin: 12px 0 4px;
	}

	.detail-list {
		list-style: none;
		padding: 0;
		margin: 0;
	}

	.detail-list li {
		padding: 0;
	}

	.detail-link {
		background: transparent;
		border: none;
		color: var(--color-accent, #6366f1);
		font-size: 12px;
		cursor: pointer;
		padding: 4px 0;
		min-height: 32px;
		min-width: auto;
		text-align: left;
	}

	.detail-link:hover {
		color: var(--color-accent-hover, #818cf8);
	}

	.detail-browse-link {
		display: inline-block;
		margin-top: 16px;
		font-size: 13px;
		color: var(--color-accent, #6366f1);
		text-decoration: none;
		font-weight: 600;
		min-height: 44px;
		min-width: auto;
		display: flex;
		align-items: center;
	}

	.detail-browse-link:hover {
		color: var(--color-accent-hover, #818cf8);
	}

	/* Graph canvas */
	.graph-canvas {
		flex: 1;
		position: relative;
		overflow: hidden;
	}

	.graph-svg {
		display: block;
		width: 100%;
		height: 100%;
		touch-action: none;
	}

	.graph-edge {
		pointer-events: none;
	}

	.graph-node {
		transition: opacity 0.3s ease;
	}

	.node-label {
		pointer-events: none;
		user-select: none;
	}

	.touch-target {
		pointer-events: all;
	}

	/* Stats overlay */
	.graph-stats {
		position: absolute;
		bottom: 12px;
		left: 12px;
		padding: 4px 10px;
		background: rgba(9, 9, 11, 0.8);
		border: 1px solid var(--color-border-default, #27272a);
		border-radius: 6px;
		font-size: 11px;
		color: var(--color-text-muted, #71717a);
		pointer-events: none;
	}

	/* Mobile toolbar */
	.mobile-toolbar {
		display: flex;
		gap: 4px;
		padding: 6px 8px;
		background: var(--color-surface-secondary, #18181b);
		border-top: 1px solid var(--color-border-default, #27272a);
	}

	.mobile-btn {
		flex: 1;
		display: flex;
		align-items: center;
		justify-content: center;
		gap: 6px;
		padding: 8px;
		background: var(--color-surface-tertiary, #27272a);
		border: 1px solid var(--color-border-default, #27272a);
		border-radius: 8px;
		color: var(--color-text-secondary, #a1a1aa);
		font-size: 12px;
		cursor: pointer;
		min-height: 44px;
		min-width: 44px;
	}

	.mobile-btn:hover,
	.mobile-btn.active {
		background: var(--color-surface-elevated, #3f3f46);
		color: var(--color-text-primary, #fafafa);
	}

	/* Mobile bottom sheet */
	.mobile-sheet {
		position: absolute;
		bottom: 52px;
		left: 0;
		right: 0;
		max-height: 50vh;
		background: var(--color-surface-secondary, #18181b);
		border-top: 1px solid var(--color-border-default, #27272a);
		border-radius: 16px 16px 0 0;
		overflow-y: auto;
		z-index: 10;
		animation: slideUp 0.2s ease-out;
	}

	@keyframes slideUp {
		from {
			transform: translateY(100%);
		}
		to {
			transform: translateY(0);
		}
	}

	.mobile-sheet-handle {
		width: 40px;
		height: 4px;
		background: var(--color-border-hover, #3f3f46);
		border-radius: 2px;
		margin: 8px auto;
	}

	.mobile-sheet-content {
		padding: 8px 16px 24px;
	}

	.mobile-sheet-content h3 {
		font-size: 16px;
		font-weight: 700;
		color: var(--color-text-primary, #fafafa);
		margin: 0 0 8px;
	}

	.mobile-filter-grid {
		display: flex;
		flex-direction: column;
		gap: 2px;
	}

	.mobile-legend-grid {
		display: grid;
		grid-template-columns: repeat(2, 1fr);
		gap: 4px;
	}
</style>
