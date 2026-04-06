## ADDED Requirements

### Requirement: All screens modeled as Screen nodes
The `screens.rb` file SHALL declare one Screen subclass for every screen in the breakdex-flutter app. Each Screen SHALL include: route, tab/modal assignment, depends_on (features/services), reads_from (tables), view_modes (if applicable), empty_state, loading_state, error_state, and interaction list.

#### Scenario: Tab screen coverage
- **WHEN** `Registry.tab_screens` is called after loading screens.rb
- **THEN** it returns 5 screens: MoveListScreen (tab :moves), FlashcardReviewScreen (tab :drill), StatsScreen (tab :progress), LabScreen (tab :lab), FlowScreen (tab :flow)

#### Scenario: Modal screen coverage
- **WHEN** `Registry.modal_screens` is called
- **THEN** it returns screens for: CreateComboScreen, MoveDetailScreen, ComboDetailScreen, BattleScreen, VideoEditorScreen, MoveAnalysisScreen, AuthScreen, SettingsScreen, SyncProvidersScreen, SyncStatusScreen, FreeSpaceScreen, RecentlyDeletedScreen

### Requirement: Screens declare routes matching GoRouter
Every Screen SHALL declare `routes` matching the exact path string in `app_router.dart`.

#### Scenario: Route verification
- **WHEN** the verification spec reads `app_router.dart`
- **THEN** every route in Screen `_routes` declarations exists as a GoRoute path

### Requirement: Screens declare empty/loading/error states
Every tab Screen SHALL declare `when_state :empty`, `when_state :loading`, and `when_state :error` with the widget/pattern used for each state.

#### Scenario: MoveListScreen empty state
- **WHEN** `MoveListScreen._states[:empty]` is read
- **THEN** it describes the EmptyState illustration + "Tap + to add your first move" message

#### Scenario: Loading state pattern
- **WHEN** a tab Screen's `:loading` state is read
- **THEN** it describes `SliverFillRemaining(Center(CircularProgressIndicator()))`

### Requirement: Screens carry semantic annotations
Every Screen SHALL include `semantics` and `answers` enabling the query engine to answer "what screen shows my review history?" or "where do I manage sync settings?"

#### Scenario: Query about review
- **WHEN** query engine processes "where do I review moves?"
- **THEN** FlashcardReviewScreen matches, returning route `/drill` and feature dependencies

### Requirement: Screens declare view modes where applicable
Screens with multiple display modes SHALL declare `view_modes` listing the available modes and how they're persisted.

#### Scenario: MoveListScreen view modes
- **WHEN** `MoveListScreen._view_modes` is read
- **THEN** it returns `[:list, :grid]` with note about SharedPreferences persistence
