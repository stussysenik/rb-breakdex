## ADDED Requirements

### Requirement: System overview dashboard
The browse mode SHALL display a landing page that shows all 8 cluster cards (Arsenal, ReviewEngine, FlowGraph, Analytics, SyncInfrastructure, DesignSystem, NativeBridge, Experimental), system-wide statistics (component count, table count, screen count, token count, animation count, edge count), and identity facets summarizing the DSL's top-level metadata. Each cluster card SHALL display the cluster name, component count within that cluster, and a list of component kinds present.

#### Scenario: Dashboard renders all clusters
- **WHEN** the user navigates to the browse mode landing page
- **THEN** the dashboard SHALL display exactly 8 cluster cards, one for each cluster in the DSL export
- **AND** each card SHALL show the cluster name, the number of components it contains, and the kinds of components present (e.g., Feature, Service, Table)

#### Scenario: System stats are accurate
- **WHEN** the dashboard loads from the exported JSON contract data
- **THEN** the stats section SHALL display the total count of components, tables, screens, tokens, animations, and graph edges
- **AND** each count MUST match the corresponding totals in the exported data

#### Scenario: Identity facets displayed
- **WHEN** the dashboard renders
- **THEN** identity facets (app name, description, platform, architecture style) SHALL be visible in a summary section above or alongside the cluster cards

### Requirement: Cluster explorer
The browse mode SHALL provide a cluster explorer view that displays all components within a selected cluster, grouped by kind (Feature, Service, Plugin, Theme, System, Table, Token, Screen, Animation). Each component entry SHALL show its name, purpose, and dependency count (total number of depends_on + reads_from + writes_to edges).

#### Scenario: Navigate from dashboard to cluster
- **WHEN** the user taps a cluster card on the dashboard (e.g., "Arsenal")
- **THEN** the app SHALL navigate to the cluster explorer view for that cluster
- **AND** the view SHALL list all components belonging to that cluster

#### Scenario: Components grouped by kind
- **WHEN** the cluster explorer view renders for a cluster containing Features, Services, and Tables
- **THEN** components SHALL be grouped under kind headings (e.g., "Features", "Services", "Tables")
- **AND** each group SHALL show its member count

#### Scenario: Component entry shows summary
- **WHEN** a component entry is displayed in the cluster explorer
- **THEN** it SHALL show the component name, its `_purpose` text, and the total count of its depends_on, reads_from, and writes_to relationships

### Requirement: Component detail view
The browse mode SHALL provide a component detail view that displays the full contract for a selected component: name, kind, cluster, purpose, semantics, all relationship lists (depends_on, reads_from, writes_to, routes, breaks_if), answers, states, invariants, and preferences. Every component name referenced in relationship lists SHALL be rendered as a tappable cross-reference link.

#### Scenario: Navigate from cluster explorer to component detail
- **WHEN** the user taps a component entry in the cluster explorer
- **THEN** the app SHALL navigate to the component detail view for that component

#### Scenario: Full contract fields displayed
- **WHEN** the component detail view renders for a component that has all contract fields populated
- **THEN** the view SHALL display sections for: purpose, semantics, depends_on, reads_from, writes_to, routes, breaks_if, answers, states, invariants, and preferences
- **AND** empty sections (fields with no data) SHALL be omitted or visually de-emphasized

#### Scenario: Relationship lists show all edges
- **WHEN** a component declares `depends_on [:moves_dao, :video_service]` and `reads_from [:moves_table]`
- **THEN** the depends_on section SHALL list "moves_dao" and "video_service"
- **AND** the reads_from section SHALL list "moves_table"

#### Scenario: Cross-reference links in relationships
- **WHEN** a relationship list entry references another component that exists in the registry (e.g., "moves_dao")
- **THEN** that entry SHALL be rendered as a tappable link
- **AND** tapping the link SHALL navigate to the component detail view for the referenced component

#### Scenario: Answers displayed as Q&A pairs
- **WHEN** a component has `answers` declared (e.g., `"how do I add a move?" => :add_move_flow`)
- **THEN** the answers section SHALL display each question and its corresponding answer

#### Scenario: States displayed with conditions
- **WHEN** a component has `states` declared (e.g., `:no_moves => { shows: :empty_illustration }`)
- **THEN** the states section SHALL display each condition and its associated behavior

### Requirement: Store inspector
The browse mode SHALL provide a store inspector view that lists all Table components grouped by their concern pattern (e.g., "core", "analytics", "sync"). Tapping a table entry SHALL reveal its columns (with types), foreign keys, and which components read from or write to that table.

#### Scenario: All tables listed and grouped
- **WHEN** the user navigates to the store inspector
- **THEN** the view SHALL list every Table component from the DSL export
- **AND** tables SHALL be grouped by their concern pattern

#### Scenario: Table detail shows columns
- **WHEN** the user taps a table entry (e.g., "moves_table")
- **THEN** the expanded detail SHALL display each column with its name and type

#### Scenario: Table detail shows foreign keys
- **WHEN** a table declares foreign keys (e.g., `combo_id → combos_table`)
- **THEN** the detail view SHALL display each foreign key with its target table
- **AND** the target table name SHALL be a tappable cross-reference link

#### Scenario: Table detail shows read/write components
- **WHEN** the table detail is expanded
- **THEN** it SHALL list all components that declare `reads_from` this table and all components that declare `writes_to` this table
- **AND** each component name SHALL be a tappable cross-reference link to its detail view

### Requirement: Screen catalog
The browse mode SHALL provide a screen catalog view that lists all Screen components grouped by their assignment (tab screens vs. modal screens). Each screen entry SHALL display its route, view modes (if any), interactions, and empty state description.

#### Scenario: Screens grouped by tab vs modal
- **WHEN** the user navigates to the screen catalog
- **THEN** the view SHALL display two groups: "Tab Screens" and "Modal Screens"
- **AND** each screen SHALL appear in the correct group based on its tab/modal assignment

#### Scenario: Screen entry shows route and view modes
- **WHEN** a screen entry is displayed (e.g., MoveListScreen)
- **THEN** it SHALL show the screen's declared route (e.g., `/moves`)
- **AND** if the screen has view modes, they SHALL be listed (e.g., `:list, :grid`)

#### Scenario: Screen entry shows interactions
- **WHEN** a screen declares interactions (e.g., `[:tap_move, :long_press_move, :swipe_to_delete]`)
- **THEN** the screen entry SHALL list all declared interactions

#### Scenario: Screen entry shows empty state
- **WHEN** a screen declares an empty state (e.g., `shows: :empty_illustration, message: "Tap + to add your first move"`)
- **THEN** the screen entry SHALL display the empty state description

### Requirement: Token and animation browser
The browse mode SHALL provide a combined token/animation browser view. Design tokens SHALL be displayed as key-value pairs grouped by token category. Animations SHALL be displayed with their name, duration, curve, and spring configuration (if applicable).

#### Scenario: Tokens displayed with values
- **WHEN** the user navigates to the token/animation browser
- **THEN** all Token components SHALL be listed with their key-value pairs
- **AND** tokens SHALL be grouped by their category or parent token set

#### Scenario: Token values rendered appropriately
- **WHEN** a token represents a color value (e.g., `primary: "#FF6B35"`)
- **THEN** the display SHALL include a color swatch alongside the hex value
- **WHEN** a token represents a spacing or sizing value (e.g., `spacing_md: 16`)
- **THEN** the display SHALL show the numeric value with its unit

#### Scenario: Animations displayed with timing
- **WHEN** an Animation component is listed
- **THEN** it SHALL display the animation name, duration (e.g., `300ms`), and curve (e.g., `easeInOut`)

#### Scenario: Spring animations show configuration
- **WHEN** an Animation component declares spring configuration (e.g., `damping: 20, stiffness: 180, mass: 1.0`)
- **THEN** the display SHALL show all spring parameters

### Requirement: Mobile-first responsive layout
The browse mode SHALL use a mobile-first responsive layout that works across phone, tablet, and desktop viewports. On phone viewports, navigation SHALL use a single-column stack with a back button. On tablet and desktop viewports, the layout MAY use a sidebar or split-pane for cluster/component navigation.

#### Scenario: Phone viewport renders single column
- **WHEN** the browse mode is viewed on a viewport narrower than 768px
- **THEN** the layout SHALL render in a single-column stack
- **AND** navigation between views SHALL use full-page transitions with a back button

#### Scenario: Tablet viewport renders with sidebar
- **WHEN** the browse mode is viewed on a viewport between 768px and 1024px
- **THEN** the layout MAY render a collapsible sidebar for cluster navigation alongside the main content area

#### Scenario: Desktop viewport renders split pane
- **WHEN** the browse mode is viewed on a viewport wider than 1024px
- **THEN** the layout MAY render a persistent sidebar for cluster and component navigation alongside a wide content area
- **AND** the content area SHALL use the additional width for richer detail display (e.g., multi-column relationship sections)

#### Scenario: Touch targets meet accessibility minimums
- **WHEN** any tappable element (cluster card, component entry, cross-reference link) is rendered on a touch device
- **THEN** the tap target SHALL be at least 44x44 CSS pixels

### Requirement: Cross-reference navigation
Every component name displayed anywhere in the browse mode (dashboard, cluster explorer, component detail, store inspector, screen catalog, token/animation browser) SHALL be a tappable link that navigates to that component's detail view. Navigation SHALL preserve browser history so the back button works correctly.

#### Scenario: Component name in cluster explorer is tappable
- **WHEN** a component name appears in the cluster explorer list
- **THEN** tapping it SHALL navigate to the component detail view for that component

#### Scenario: Component name in relationship list is tappable
- **WHEN** a component name appears in a depends_on, reads_from, or writes_to list on a component detail view
- **THEN** tapping it SHALL navigate to the detail view of the referenced component

#### Scenario: Table name in foreign key reference is tappable
- **WHEN** a table name appears as a foreign key target in the store inspector
- **THEN** tapping it SHALL navigate to the detail view of the referenced table

#### Scenario: Back button preserves history
- **WHEN** the user navigates from the dashboard to a cluster to a component detail
- **THEN** pressing the browser back button SHALL return to the cluster explorer
- **AND** pressing back again SHALL return to the dashboard

#### Scenario: Deep link to component detail
- **WHEN** the user navigates directly to a URL like `/browse/component/Arsenal::MoveLibrary`
- **THEN** the component detail view for Arsenal::MoveLibrary SHALL render correctly
- **AND** the back button or breadcrumb SHALL allow navigation up to the cluster and dashboard levels
