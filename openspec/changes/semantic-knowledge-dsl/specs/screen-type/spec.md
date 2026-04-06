## ADDED Requirements

### Requirement: Screen is a Component subclass with kind :screen
The gem SHALL provide a `Screen` class inheriting from `Component` with `kind` returning `:screen`. Screen subclasses SHALL auto-register in Registry.

#### Scenario: Screen subclass registers with correct kind
- **WHEN** a class inherits from `Screen` and declares `purpose`
- **THEN** `Registry.find(class_name).kind` returns `:screen`

### Requirement: Screen supports tab declaration
Screen SHALL provide a `tab` class method accepting a tab name symbol, indicating this screen is one of the 5 bottom nav tabs.

#### Scenario: Declaring a tab screen
- **WHEN** a Screen calls `tab :moves`
- **THEN** `ScreenSubclass._tab` returns `:moves`

### Requirement: Screen supports modal declaration
Screen SHALL provide a `modal` class method accepting a boolean (default true), indicating this screen renders as a full-screen modal without bottom nav.

#### Scenario: Declaring a modal screen
- **WHEN** a Screen calls `modal true`
- **THEN** `ScreenSubclass._modal` returns `true`

### Requirement: Screen supports empty_state, loading_state, error_state declarations
Screen SHALL provide class methods for declaring the three async states with text descriptions of the UI behavior.

#### Scenario: Declaring all three states
- **WHEN** a Screen calls `empty_state "No moves yet"`, `loading_state "CircularProgressIndicator"`, `error_state "Center(Text('Error: $e'))"`
- **THEN** all three values are stored and accessible

### Requirement: Screen supports view_modes declaration
Screen SHALL provide a `view_modes` class method accepting symbols for the available display modes.

#### Scenario: Declaring view modes
- **WHEN** a Screen calls `view_modes :list, :grid`
- **THEN** `ScreenSubclass._view_modes` returns `[:list, :grid]`

### Requirement: Screen supports overflow declaration
Screen SHALL provide an `overflow` class method accepting a strategy symbol and options hash describing how content overflows.

#### Scenario: Declaring overflow behavior
- **WHEN** a Screen calls `overflow :sliver_list, container: "CustomScrollView"`
- **THEN** `ScreenSubclass._overflow` contains the strategy and options

### Requirement: Screen supports interaction declaration
Screen SHALL provide an `interaction` class method accepting symbols for available user interactions.

#### Scenario: Declaring interactions
- **WHEN** a Screen calls `interaction :search, :filter, :sort, :add`
- **THEN** `ScreenSubclass._interactions` returns `[:search, :filter, :sort, :add]`

### Requirement: Registry provides screen query methods
Registry SHALL provide `screens` method returning all Screen-kind components, `tab_screens` returning screens with a tab assignment, and `modal_screens` returning screens with modal: true.

#### Scenario: Querying tab screens
- **WHEN** 5 screens have `tab` declared
- **THEN** `Registry.tab_screens` returns exactly those 5
