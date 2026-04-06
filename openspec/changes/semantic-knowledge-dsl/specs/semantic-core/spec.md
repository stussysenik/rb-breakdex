## ADDED Requirements

### Requirement: Component supports semantics declaration
The Component base class SHALL provide a `semantics` class method that accepts a string describing the component's meaning in natural language. Calling with no arguments SHALL return the stored value.

#### Scenario: Declaring semantics on a Feature
- **WHEN** a Feature subclass calls `semantics "the atomic unit of the arsenal"`
- **THEN** `FeatureSubclass.semantics` returns `"the atomic unit of the arsenal"`

#### Scenario: Semantics included in contract export
- **WHEN** `contract` is called on a component with semantics declared
- **THEN** the returned hash includes `semantics: "the atomic unit of the arsenal"`

### Requirement: Component supports answers declaration
The Component base class SHALL provide an `answers` class method that accepts a question string and a `with:` keyword containing the answer (string or symbol or array). Multiple calls accumulate. Calling with no arguments SHALL return the stored hash.

#### Scenario: Declaring answers on a Feature
- **WHEN** a Feature subclass calls `answers "how do I add a move?", with: :add_move_flow`
- **THEN** `FeatureSubclass._answers` returns `{ "how do I add a move?" => :add_move_flow }`

#### Scenario: Multiple answers accumulate
- **WHEN** a Feature declares two `answers` calls
- **THEN** `_answers` contains both entries

### Requirement: Component supports when_state declaration
The Component base class SHALL provide a `when_state` class method that accepts a condition symbol and keyword arguments describing the behavior. Multiple calls accumulate under different conditions. Calling `_states` with no arguments SHALL return the stored hash.

#### Scenario: Declaring when_state for empty condition
- **WHEN** a Feature calls `when_state :no_moves, shows: :empty_illustration, message: "Tap + to add"`
- **THEN** `FeatureSubclass._states[:no_moves]` returns `{ shows: :empty_illustration, message: "Tap + to add" }`

#### Scenario: Multiple conditions on one component
- **WHEN** a Feature declares `when_state :no_moves` and `when_state :loading`
- **THEN** `_states` contains both `:no_moves` and `:loading` keys

### Requirement: Component supports prefer declaration
The Component base class SHALL provide a `prefer` class method that accepts a pattern symbol, `over:` keyword, and `because:` keyword. Multiple calls accumulate.

#### Scenario: Declaring a preference
- **WHEN** a Feature calls `prefer :move_repository, over: :moves_dao_direct, because: "Repository wraps sync logging"`
- **THEN** `FeatureSubclass._preferences` contains `{ use: :move_repository, over: :moves_dao_direct, reason: "Repository wraps sync logging" }`

### Requirement: Component supports invariant declaration
The Component base class SHALL provide an `invariant` class method that accepts a description string and optional `enforced_by:` keyword. Multiple calls accumulate.

#### Scenario: Declaring an invariant
- **WHEN** a Feature calls `invariant "Move names are unique", enforced_by: :sqlite_trigger`
- **THEN** `FeatureSubclass._invariants` contains `{ rule: "Move names are unique", enforced_by: :sqlite_trigger }`

### Requirement: Semantic fields included in contract export
The `contract` method SHALL include `semantics`, `answers`, `states`, `preferences`, and `invariants` fields in the exported hash when present.

#### Scenario: Full semantic contract
- **WHEN** a component has all semantic fields declared
- **THEN** `contract` returns a hash with keys `:semantics`, `:answers`, `:states`, `:preferences`, `:invariants` alongside existing structural keys

### Requirement: Registration triggered by semantic methods
Calling any semantic method (`semantics`, `answers`, `when_state`, `prefer`, `invariant`) on a Component subclass SHALL trigger `ensure_registered!` so the component appears in the Registry.

#### Scenario: Component registered via semantics call
- **WHEN** a named Component subclass calls only `semantics "test"`
- **THEN** the component is registered in `Registry` and findable by name
