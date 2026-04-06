## ADDED Requirements

### Requirement: Animation is a Component subclass with kind :animation
The gem SHALL provide an `Animation` class inheriting from `Component` with `kind` returning `:animation`. Animation subclasses SHALL auto-register in Registry.

#### Scenario: Animation subclass registers with correct kind
- **WHEN** a class inherits from `Animation` and declares `purpose`
- **THEN** `Registry.find(class_name).kind` returns `:animation`

### Requirement: Animation supports duration declaration
Animation SHALL provide a `duration` class method accepting a name symbol and millisecond integer.

#### Scenario: Declaring durations
- **WHEN** an Animation calls `duration :fast01, 70` and `duration :moderate01, 150`
- **THEN** `AnimationSubclass._durations` returns `{ fast01: 70, moderate01: 150 }`

### Requirement: Animation supports curve declaration
Animation SHALL provide a `curve` class method accepting a name symbol and a string or symbol describing the easing function.

#### Scenario: Declaring curves
- **WHEN** an Animation calls `curve :productive, "easeInOutCubic"`
- **THEN** `AnimationSubclass._curves` returns `{ productive: "easeInOutCubic" }`

### Requirement: Animation supports spring declaration
Animation SHALL provide a `spring` class method accepting a name symbol and keyword options (mass, stiffness, damping).

#### Scenario: Declaring springs
- **WHEN** an Animation calls `spring :gentle, mass: 1, stiffness: 200, damping: 15`
- **THEN** `AnimationSubclass._springs` returns `{ gentle: { mass: 1, stiffness: 200, damping: 15 } }`

### Requirement: Animation supports respects declaration
Animation SHALL provide a `respects` class method accepting symbols for accessibility preferences that disable or reduce the animation.

#### Scenario: Declaring accessibility respects
- **WHEN** an Animation calls `respects :prefers_reduced_motion, :low_memory`
- **THEN** `AnimationSubclass._respects` returns `[:prefers_reduced_motion, :low_memory]`

### Requirement: Registry provides animation query methods
Registry SHALL provide `animations` method returning all Animation-kind components.

#### Scenario: Querying animations
- **WHEN** multiple Animation subclasses are registered
- **THEN** `Registry.animations` returns all of them
