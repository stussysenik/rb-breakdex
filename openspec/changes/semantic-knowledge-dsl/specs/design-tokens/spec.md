## ADDED Requirements

### Requirement: Color system modeled as Token node
The `design_tokens.rb` file SHALL declare a ColorSystem Token with exact hex values for: light mode (6 core colors), dark mode (6 core colors), mono light (6 colors), mono dark (6 colors), accent color, learning state colors (3: new/learning/mastery), and review action colors (4: again/hard/good/easy).

#### Scenario: Light mode colors declared
- **WHEN** `ColorSystem._values` or `_modes[:light]` is read
- **THEN** it contains `bg: "#F8FAFC"`, `card: "#FFFFFF"`, `fill: "#F1F5F9"`, `text: "#0B0D12"`, `secondary: "#5A6272"`, `separator: "#D9E0EA"`

#### Scenario: State colors declared
- **WHEN** `ColorSystem._values` is read for state colors
- **THEN** it contains `state_new: "#E45D7A"`, `state_learning: "#2F6BFF"`, `state_mastery: "#1F8A70"`

#### Scenario: Action colors declared
- **WHEN** `ColorSystem._values` is read for action colors
- **THEN** it contains `action_again: "#C23B2A"`, `action_hard: "#B7791F"`, `action_good: "#1F7A4F"`, `action_easy: "#0D9F9A"`

### Requirement: Typography system modeled as Token node
The `design_tokens.rb` file SHALL declare a Typography Token with: font families (6: inter, outfit, poppins, space_mono, jetbrains_mono, system), type scale (7 levels with size/weight/line_height from IBM Carbon Productive), and font weights.

#### Scenario: Type scale declared
- **WHEN** `Typography._scale` is read
- **THEN** it contains `title_large: { size: 30, weight: 700, line_height: 36 }`, `body_medium: { size: 16, weight: 400, line_height: 24 }`, etc.

#### Scenario: Font families declared
- **WHEN** `Typography._values` is read for font families
- **THEN** it lists all 6 families with their display names

### Requirement: Spacing system modeled as Token node
The `design_tokens.rb` file SHALL declare a Spacing Token with the 7-step scale (xs through xxl) and the 5-step radius scale.

#### Scenario: Spacing scale declared
- **WHEN** `Spacing._scale` is read
- **THEN** it contains `xs: 4, sm: 8, md: 16, lg: 24, xl: 32, xxl: 48, screen_edge: 20`

#### Scenario: Radius scale declared
- **WHEN** `Radius._scale` or similar is read
- **THEN** it contains `xs: 6, sm: 10, md: 16, lg: 22, xl: 30`

### Requirement: Depth system modeled as Token node
The `design_tokens.rb` file SHALL declare a Depth Token with: z-index semantic layers (5 levels), depth level presets (5 levels with scale/blur/shadow/parallax), and shadow presets (4: soft/raised/focus/layered).

#### Scenario: Z-index layers declared
- **WHEN** `Depth._values` is read for z-index
- **THEN** it contains `background: -1, content: 0, raised: 1, overlay: 2, top: 3`

#### Scenario: Shadow presets declared
- **WHEN** shadow values are read
- **THEN** soft (blur: 12, offset_y: 4), raised (blur: 22, offset_y: 10), focus (blur: 34, offset_y: 16), and layered (two-shadow stack) are declared with light and dark mode variants

### Requirement: Design tokens carry semantic annotations
Every Token SHALL include `semantics`, `answers`, and `when_state` declarations enabling the query engine to answer questions like "what color does a new move use?" or "what font is the default?"

#### Scenario: Color token answers query
- **WHEN** query engine processes "what color does a new move use?"
- **THEN** ColorSystem's answers/semantics match, returning `state_new: "#E45D7A"`

### Requirement: Verification against Flutter source
Verification specs SHALL compare declared token values against the actual Flutter design files: `core/design/colors.dart`, `typography.dart`, `spacing.dart`, `depth.dart`.

#### Scenario: Color verification
- **WHEN** the verification spec reads `colors.dart`
- **THEN** every hex value in `ColorSystem._values` matches the corresponding `AppColors` constant
