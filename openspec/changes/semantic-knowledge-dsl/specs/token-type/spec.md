## ADDED Requirements

### Requirement: Token is a Component subclass with kind :token
The gem SHALL provide a `Token` class inheriting from `Component` with `kind` returning `:token`. Token subclasses SHALL auto-register in Registry.

#### Scenario: Token subclass registers with correct kind
- **WHEN** a class inherits from `Token` and declares `purpose`
- **THEN** `Registry.find(class_name).kind` returns `:token`

### Requirement: Token supports value declaration
Token SHALL provide a `value` class method accepting a name symbol and a value (string, number, or hash). Multiple calls accumulate.

#### Scenario: Declaring color values
- **WHEN** a Token calls `value :light_bg, "#F8FAFC"` and `value :dark_bg, "#090B10"`
- **THEN** `TokenSubclass._values` returns `{ light_bg: "#F8FAFC", dark_bg: "#090B10" }`

### Requirement: Token supports mode declaration
Token SHALL provide a `mode` class method accepting a mode name and keyword values. This models themed variants (light/dark/mono).

#### Scenario: Declaring mode variants
- **WHEN** a Token calls `mode :light, bg: "#F8FAFC", text: "#0B0D12"` and `mode :dark, bg: "#090B10", text: "#F7FAFF"`
- **THEN** `TokenSubclass._modes` returns both mode definitions

### Requirement: Token supports scale declaration
Token SHALL provide a `scale` class method accepting a hash mapping names to values. This models spacing scales, type scales, and depth levels.

#### Scenario: Declaring a spacing scale
- **WHEN** a Token calls `scale xs: 4, sm: 8, md: 16, lg: 24, xl: 32`
- **THEN** `TokenSubclass._scale` returns the ordered hash

### Requirement: Token values accessible for verification
All declared values, modes, and scales SHALL be accessible as hashes for verification specs to compare against Flutter design token source files.

#### Scenario: Verifying a color value
- **WHEN** a verification spec reads `AppColors.lightBg` from `colors.dart`
- **THEN** it can compare against `ColorSystem._values[:light_bg]` from the DSL

### Requirement: Registry provides token query methods
Registry SHALL provide `tokens` method returning all Token-kind components, and `token_values(name)` returning a specific Token's values hash.

#### Scenario: Querying all tokens
- **WHEN** multiple Token subclasses are registered
- **THEN** `Registry.tokens` returns all of them
