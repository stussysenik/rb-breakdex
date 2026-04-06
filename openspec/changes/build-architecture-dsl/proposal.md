## Why

Breakdex spans two repositories (Flutter active, Swift ancestor) with 20+ database tables, 100+ Riverpod providers, 8 native Swift plugins, multi-provider cloud sync, and an FSRS scheduling engine. No single artifact captures the system's structure, dependencies, blast radius, and contracts in a way that humans can read and agents can parse without hallucinating. The `BREAKDEX_ARCHITECTURE.md` document captures this knowledge in English — but it's static prose, not queryable structure. A Ruby DSL makes this architecture machine-readable while staying human-friendly.

## What Changes

- Introduce a Ruby gem (`breakdex`) that models the entire Breakdex system architecture as a declarative DSL
- DSL classes map 1:1 to real repo clusters: Arsenal, Review Engine, Flow Graph, Analytics, Sync, Design System, Native Bridge, Lab/Battle
- Every DSL declaration (`depends_on`, `writes_to`, `breaks_if`, etc.) traces to actual files, tables, routes, and providers in the Flutter repo
- Provide a `breakdex` CLI that can query the architecture: list clusters, trace dependencies, compute blast radius for a given file/table change
- Include the Swift ancestor as a `Legacy` module so agents can reason about both repos
- Ship with RSpec tests that validate DSL declarations against the actual repo structure

## Capabilities

### New Capabilities
- `dsl-core`: Core DSL engine — base classes (`System`, `Feature`, `Service`, `Plugin`, `Theme`), declarative methods (`depends_on`, `writes_to`, `reads_from`, `breaks_if`, `renders_with`, `configured_by`, `validated_by`, `routes`, `status`), and a registry that collects all declared components
- `architecture-model`: Full Breakdex architecture expressed in DSL — all 8 clusters, entities, screens, services, sync components, native plugins, and the Swift ancestor, grounded in actual repo evidence
- `dependency-graph`: Queryable dependency graph built from DSL declarations — "if I touch X, what else is affected?" with traversal for upstream, downstream, and blast radius computation
- `cli-interface`: Command-line tool (`breakdex`) for querying the architecture — `breakdex clusters`, `breakdex blast-radius moves_table`, `breakdex trace FlashcardReviewScreen`, `breakdex contracts`
- `contract-registry`: Component/contract registry extracted from DSL — name, kind, owns, reads, writes, failure modes, safe-change notes — queryable by agents and humans

### Modified Capabilities

_(none — greenfield project)_

## Impact

- **New files**: Ruby gem structure under `lib/`, `spec/`, `bin/`, `Gemfile`, `breakdex.gemspec`
- **Dependencies**: Ruby >= 3.0, no heavy external gems (Thor for CLI, optionally)
- **Existing code**: Zero impact — this is a new standalone project in the `rb-breakdex` workspace
- **Agents**: Can `require 'breakdex'` and programmatically query architecture, or use CLI output as context
- **Humans**: Can read `lib/breakdex/architecture.rb` as a living architecture document
