<script lang="ts">
	/**
	 * Graph page — interactive dependency graph visualization.
	 *
	 * Renders all Breakdex architecture components as a force-directed graph
	 * with cluster/edge filtering, blast radius highlighting, and responsive layout.
	 */

	import ForceGraph from '$lib/components/ForceGraph.svelte';
	import { components, graph } from '$lib/data';
</script>

<svelte:head>
	<title>Graph - Breakdex</title>
</svelte:head>

<ForceGraph {components} graphData={graph} />
