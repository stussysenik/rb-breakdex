## ADDED Requirements

### Requirement: Identity module with dual-facet composition
The `identity.rb` file SHALL declare an Identity module expressing Breakdex's two primary facets: memory_machine and movement_journal. Each facet SHALL declare what it's composed from (component symbols), what questions it answers, and how it expresses identity.

#### Scenario: Memory machine facet
- **WHEN** `Identity::MemoryMachine` is inspected
- **THEN** it lists composition from [:fsrs_scheduler, :flashcard_review, :progress_dashboard, :achievements], answers questions about retention/scheduling/mastery, and describes expression as "scientific memory modeling"

#### Scenario: Movement journal facet
- **WHEN** `Identity::MovementJournal` is inspected
- **THEN** it lists composition from [:move_library, :combo_sequencer, :aura_network, :lab, :video_service], answers questions about moves/combos/flow/practice, and describes expression as "video-first movement documentation"

### Requirement: Identity answers meta-questions
The Identity module SHALL declare `answers` for meta-questions about the product: "what is breakdex?", "who is it for?", "what problem does it solve?", "what makes it different?"

#### Scenario: Query about product identity
- **WHEN** query engine processes "what is breakdex?"
- **THEN** Identity module matches, returning: "a video-first spaced-repetition practice engine for breakdancers — part memory machine, part movement journal"

### Requirement: Identity declares operating principles
The Identity module SHALL declare invariants representing core product principles: offline-first, video-first, single-user, honest mastery tracking (no vanity metrics), and respect for the practitioner's time.

#### Scenario: Invariants queryable
- **WHEN** `Identity._invariants` is read
- **THEN** it includes principles about offline-first, video-first, honest mastery tracking

### Requirement: Identity resolves to product
The Identity module SHALL declare a `resolves_to` method or constant describing the product's technical stack and deployment: Flutter/Dart, Drift SQLite, Riverpod, GoRouter, FSRS 2.0, iOS App Store.

#### Scenario: Technical identity
- **WHEN** `Identity.resolves_to` or similar is inspected
- **THEN** it includes the core tech stack and deployment target
