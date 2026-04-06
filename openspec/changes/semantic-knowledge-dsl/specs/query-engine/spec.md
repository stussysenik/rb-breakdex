## ADDED Requirements

### Requirement: CLI provides query command
The CLI SHALL provide a `query QUESTION` command that accepts a natural language question string, matches it against component semantic fields, and returns ranked results with trace paths.

#### Scenario: Query matching an answers declaration
- **WHEN** user runs `breakdex query "what happens when a move has no video?"`
- **THEN** the CLI returns components whose `_answers` or `_states` match "move", "no", "video" keywords, ranked by relevance score, with each result showing the component name, matched field, and answer content

#### Scenario: Query matching semantics text
- **WHEN** user runs `breakdex query "spaced repetition scheduling"`
- **THEN** the CLI returns components whose `_semantics` or `_purpose` text contains matching keywords, with FsrsScheduler ranked highest

#### Scenario: No results
- **WHEN** user runs `breakdex query "quantum computing"`
- **THEN** the CLI returns "No matches found. Try: breakdex what_if <condition> or breakdex how_to <action>"

### Requirement: CLI provides what_if command
The CLI SHALL provide a `what_if CONDITION` command that scans all components' `_states` for matching condition keys and returns each component's declared behavior for that condition.

#### Scenario: Tracing a condition across components
- **WHEN** user runs `breakdex what_if no_video`
- **THEN** the CLI returns every component that has `when_state :no_video` declared, showing the component name and its full behavior hash (shows, message, allows, blocks, falls_back_to)

#### Scenario: Partial condition match
- **WHEN** user runs `breakdex what_if video`
- **THEN** the CLI returns components with conditions containing "video" in the key name (e.g., `:no_video`, `:video_icloud_stalled`)

#### Scenario: No matching conditions
- **WHEN** user runs `breakdex what_if earthquake`
- **THEN** the CLI returns "No components declare behavior for 'earthquake'"

### Requirement: CLI provides how_to command
The CLI SHALL provide a `how_to ACTION` command that scans `_answers` keys and `_provides` symbols for matching action keywords and returns the requirements chain.

#### Scenario: Tracing how to add a move
- **WHEN** user runs `breakdex how_to "add a move"`
- **THEN** the CLI returns matched `answers` entries showing: the answer content, touched tables, required services, UI entry points, and any invariants that apply

#### Scenario: Tracing how to build a screen
- **WHEN** user runs `breakdex how_to "build a new screen"`
- **THEN** the CLI returns Screen type requirements: route in GoRouter, tab/modal assignment, required design tokens, recommended async patterns, and empty/loading/error state contract

### Requirement: Query scoring algorithm
The query engine SHALL tokenize input into lowercase words, strip common stop words (a, the, is, are, do, does, what, when, how, if, to, for, in, on, of, with, and, or, by), and score each component by word overlap against: `_answers` keys (3x weight), `_semantics` (2x weight), `_purpose` (1x weight), `_states` condition names (2x weight). Results below 0.3 score SHALL be excluded.

#### Scenario: Scoring weights produce correct ranking
- **WHEN** a component has `answers "how do I add a move?"` and another has `purpose "CRUD for moves"`
- **THEN** a query "add a move" ranks the first component higher (answers 3x vs purpose 1x)

### Requirement: Query results include graph trace
Each query result SHALL include a trace section showing upstream and downstream components from the Graph, so the user sees the full context chain.

#### Scenario: Trace included in query result
- **WHEN** query matches `Arsenal::MoveLibrary`
- **THEN** the result includes "Upstream: moves_dao, video_service, ..." and "Downstream: flashcard_review, flow_screen, ..."

### Requirement: Registry provides semantic search methods
Registry SHALL provide `search_answers(keywords)`, `search_states(condition)`, and `search_semantics(keywords)` methods that the CLI commands and programmatic callers can use.

#### Scenario: Programmatic semantic search
- **WHEN** code calls `Registry.search_answers(["move", "add"])`
- **THEN** it returns an array of `{ component:, question:, answer:, score: }` hashes ranked by score
