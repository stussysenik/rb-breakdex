## ADDED Requirements

### Requirement: Motion timing modeled as Animation node
The `motion.rb` file SHALL declare a MotionTiming Animation with the 5 IBM Carbon-based durations: fast01 (70ms), fast02 (110ms), moderate01 (150ms), moderate02 (240ms), slow01 (400ms).

#### Scenario: All durations declared
- **WHEN** `MotionTiming._durations` is read
- **THEN** it contains all 5 durations with exact millisecond values matching `AppMotion` constants

### Requirement: Motion curves modeled as Animation node
The `motion.rb` file SHALL declare motion curves: productive (easeInOutCubic), expressive (easeOutBack), entrance (easeOut), and two spring definitions (gentle: mass 1/stiffness 200/damping 15, bouncy: mass 1/stiffness 150/damping 10).

#### Scenario: Curves and springs declared
- **WHEN** `MotionCurves._curves` and `_springs` are read
- **THEN** they contain all 3 curves and 2 springs with exact parameter values

### Requirement: Celebration overlay modeled as Animation node
The `motion.rb` file SHALL declare a CelebrationOverlay Animation describing: 1500ms total duration, 28 particles, 4 base colors + accent, spring curve for title, elastic out for scale, fade interval 0.7-1.0.

#### Scenario: Celebration spec complete
- **WHEN** `CelebrationOverlay` Animation is inspected
- **THEN** it includes duration, particle count, color sources, curve descriptions, and auto-dismiss behavior

### Requirement: Pressable feedback modeled as Animation node
The `motion.rb` file SHALL declare a PressableFeedback Animation describing: scale 1.0 → 0.98, forward duration moderate01 (150ms), reverse duration moderate02 (240ms), easeInQuad press / easeOutBack release, haptic feedback on tap-down.

#### Scenario: Pressable spec matches Flutter widget
- **WHEN** `PressableFeedback` Animation is inspected
- **THEN** scale_end, forward_duration, reverse_duration, curves, and haptic are all declared

### Requirement: Animations declare accessibility kill switches
Every Animation SHALL declare `respects` for applicable accessibility preferences. The MotionTiming system SHALL declare the global kill switch: `prefers_reduced_motion` disables pixel engine and reduces all transitions.

#### Scenario: Reduced motion respected
- **WHEN** `MotionTiming._respects` is read
- **THEN** it includes `:prefers_reduced_motion`

### Requirement: Animations carry semantic annotations
Animation nodes SHALL include `semantics` and `answers` declarations enabling the query engine to answer "what animation does the celebration use?" or "how does press feedback work?"

#### Scenario: Query about press feedback
- **WHEN** query engine processes "how does press feedback work?"
- **THEN** PressableFeedback answers match, returning scale/duration/curve details
