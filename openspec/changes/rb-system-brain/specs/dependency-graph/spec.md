## ADDED Requirements

### Requirement: Force-directed graph rendering
The system SHALL render the architecture as an interactive force-directed graph where each node represents a component and each edge represents a declared relationship. The layout SHALL use physics-based simulation to position nodes, minimizing edge crossings. The user SHALL be able to drag nodes to reposition them, zoom in/out via scroll or pinch, and pan the viewport via click-drag on the background.

#### Scenario: Graph renders all components and edges from exported data
- **WHEN** the dependency graph view loads with DSL export data containing 16+ components and their declared relationships
- **THEN** the graph renders a node for every component and a directed edge for every relationship declared via `depends_on`, `writes_to`, `reads_from`, `renders_with`, `edited_by`, `configured_by`, `touches`, `breaks_if`, `validated_by`, and `foreign_key`

#### Scenario: Drag repositions a node
- **WHEN** the user drags a node to a new position
- **THEN** the node moves to the dragged position and connected edges update in real time
- **AND** the physics simulation re-stabilizes around the new position

#### Scenario: Zoom and pan
- **WHEN** the user scrolls (or pinches on touch) to zoom and drags the background to pan
- **THEN** the viewport zooms centered on the cursor and pans accordingly, keeping all labels readable

### Requirement: Node visual encoding
Each node SHALL encode three dimensions of information: cluster membership via color, component kind via shape, and connectivity via size. The system SHALL provide a legend mapping colors to clusters and shapes to kinds.

#### Scenario: Node color reflects cluster
- **WHEN** the graph renders a component belonging to the "Data" cluster
- **THEN** that node's fill color matches the color assigned to the "Data" cluster
- **AND** a component in the "Practice" cluster uses a different color

#### Scenario: Node shape reflects component kind
- **WHEN** the graph renders components of different kinds
- **THEN** Feature components render as circles, Service components as diamonds, Table components as squares, Screen components as hexagons, Plugin components as triangles, Theme components as rounded rectangles, System components as octagons, Token components as stars, and Animation components as pentagons

#### Scenario: Node size scales with connection count
- **WHEN** component A has 8 total connections (incoming + outgoing edges) and component B has 2
- **THEN** node A renders visibly larger than node B

### Requirement: Edge visual encoding
Each edge SHALL visually encode its relationship type through line style, color, and direction. All edges SHALL render as directed arrows from the declaring component to the referenced target.

#### Scenario: depends_on edges render as solid arrows
- **WHEN** the graph contains a `depends_on` relationship from MoveLibrary to moves_dao
- **THEN** the edge renders as a solid line with an arrowhead pointing to moves_dao

#### Scenario: reads_from edges render as dashed arrows
- **WHEN** the graph contains a `reads_from` relationship
- **THEN** the edge renders as a dashed line with an arrowhead

#### Scenario: breaks_if edges render in red
- **WHEN** the graph contains a `breaks_if` relationship
- **THEN** the edge renders in red (regardless of line style) to signal a breakage dependency

#### Scenario: foreign_key edges render as dotted arrows
- **WHEN** the graph contains a `foreign_key` relationship between two Tables
- **THEN** the edge renders as a dotted line with an arrowhead

#### Scenario: writes_to edges are visually distinct from reads_from
- **WHEN** the graph contains both `writes_to` and `reads_from` edges
- **THEN** the two edge types are distinguishable by line style or color

### Requirement: Cluster filtering
The system SHALL provide toggle controls to show or hide components by cluster and to filter edges by relationship type. Filtering MUST update the graph in place without a full re-render.

#### Scenario: Toggle a cluster off
- **WHEN** the user toggles the "Data" cluster off
- **THEN** all nodes belonging to the "Data" cluster and all edges connected to those nodes disappear from the graph
- **AND** the remaining nodes re-stabilize their layout

#### Scenario: Toggle a cluster back on
- **WHEN** the user toggles the "Data" cluster back on after it was hidden
- **THEN** the hidden nodes and their edges reappear and the layout re-stabilizes

#### Scenario: Filter by edge type
- **WHEN** the user deselects the `reads_from` edge type filter
- **THEN** all `reads_from` edges disappear from the graph while nodes and other edge types remain visible

#### Scenario: Combined cluster and edge filters
- **WHEN** the user hides the "Sync" cluster and disables `foreign_key` edges
- **THEN** both filters apply simultaneously, removing Sync cluster nodes and all foreign_key edges

### Requirement: Blast radius highlighting
When the user selects a node, the system SHALL invoke the Graph engine's `blast_radius` logic to highlight all affected components. Direct-risk components SHALL be highlighted in red and transitive-risk components SHALL be highlighted in orange. Non-affected nodes and edges SHALL dim to provide contrast.

#### Scenario: Blast radius on a Table node
- **WHEN** the user selects the `moves_table` node
- **THEN** components that `reads_from` or `writes_to` `moves_table` highlight in red (direct risk)
- **AND** components transitively downstream of those direct components highlight in orange (transitive risk)
- **AND** all other nodes and edges dim to reduced opacity

#### Scenario: Blast radius clears on deselection
- **WHEN** the user clicks the background or presses Escape after a blast radius highlight is active
- **THEN** the blast radius highlighting clears and all nodes return to their default visual state

#### Scenario: Blast radius respects breaks_if declarations
- **WHEN** component X declares `breaks_if :moves_table_schema_changes` and the user selects `moves_table`
- **THEN** component X appears as direct risk (red) even if it has no other edge to `moves_table`

### Requirement: Node selection and detail panel
When the user taps or clicks a node, the system SHALL display a detail panel showing the component's name, kind, cluster, description, upstream dependencies, and downstream dependents. The panel SHALL include a link to the browse-mode detail view for that component.

#### Scenario: Tap a node to open the detail panel
- **WHEN** the user taps the `MoveLibrary` node
- **THEN** a detail panel appears showing: name ("MoveLibrary"), kind ("Feature"), cluster, and a description or summary if available

#### Scenario: Detail panel shows upstream and downstream lists
- **WHEN** the detail panel is open for `MoveLibrary`
- **THEN** the panel lists all upstream components (from `Graph.upstream("MoveLibrary")`) and all downstream components (from `Graph.downstream("MoveLibrary")`)

#### Scenario: Detail panel links to browse-mode
- **WHEN** the detail panel is open for any component
- **THEN** the panel includes a clickable link that navigates to the browse-mode detail view for that component (e.g., `/browse/components/MoveLibrary`)

#### Scenario: Clicking a different node switches the panel
- **WHEN** the detail panel is open for `MoveLibrary` and the user clicks `FsrsScheduler`
- **THEN** the detail panel updates to show `FsrsScheduler`'s information

### Requirement: Cycle detection overlay
The system SHALL provide a toggle to overlay cycle information from `Graph.cycles()`. When enabled, components and edges participating in a cycle SHALL receive a distinct visual treatment that does not conflict with blast radius highlighting.

#### Scenario: No cycles detected
- **WHEN** the user enables the cycle detection overlay and `Graph.cycles()` returns an empty array
- **THEN** the system displays a message indicating no cycles were detected and no visual changes are applied

#### Scenario: Cycles detected and highlighted
- **WHEN** the user enables the cycle detection overlay and `Graph.cycles()` returns one or more cycles
- **THEN** nodes participating in a cycle receive a distinct border treatment (e.g., thick pulsing outline)
- **AND** edges forming the cycle receive a distinct treatment (e.g., animated or glowing)

#### Scenario: Cycle overlay coexists with blast radius
- **WHEN** both cycle detection overlay and blast radius highlighting are active simultaneously
- **THEN** cycle indicators (borders/outlines) remain visible on top of blast radius color fills without visual conflict

### Requirement: Responsive layout
The dependency graph SHALL adapt to both desktop and mobile viewports. On desktop, the full interactive experience SHALL be available. On mobile, the system SHALL provide a simplified but functional layout.

#### Scenario: Desktop renders full interactive graph
- **WHEN** the viewport width is 1024px or wider
- **THEN** the graph renders with full physics simulation, drag/zoom/pan, detail panel as a sidebar, and all filter controls visible

#### Scenario: Mobile renders simplified graph
- **WHEN** the viewport width is below 768px
- **THEN** the graph renders with reduced physics complexity for performance
- **AND** the detail panel appears as a bottom sheet instead of a sidebar
- **AND** filter controls collapse into an expandable menu

#### Scenario: Touch interactions on mobile
- **WHEN** the user interacts with the graph on a touch device
- **THEN** pinch-to-zoom, single-finger pan, and tap-to-select MUST work without conflicting with browser scroll or navigation gestures
