## 1. Gem Scaffold

- [x] 1.1 Create gem structure: `breakdex.gemspec`, `Gemfile`, `lib/breakdex.rb`, `lib/breakdex/version.rb`, `bin/breakdex`, `spec/spec_helper.rb`, `.rspec`
- [x] 1.2 Add Thor dependency to gemspec for CLI
- [x] 1.3 Verify `bundle install` succeeds and `ruby -e "require 'breakdex'"` loads without error

## 2. DSL Core Engine

- [x] 2.1 Implement `Breakdex::Registry` singleton with `register`, `find`, `features`, `services`, `plugins`, `clusters`, `depending_on` methods
- [x] 2.2 Implement `Breakdex::Component` base class with declarative methods: `purpose`, `depends_on`, `writes_to`, `reads_from`, `renders_with`, `edited_by`, `configured_by`, `touches`, `breaks_if`, `validated_by`, `routes`, `status`, `platform`, `language`, `file`, `safe_change`, `failure_mode`
- [x] 2.3 Implement subclasses: `Breakdex::System`, `Breakdex::Feature`, `Breakdex::Service`, `Breakdex::Plugin`, `Breakdex::Theme` — each auto-registers on `inherited`
- [x] 2.4 Implement module-level cluster detection (classes inside `module Arsenal` register under cluster `"Arsenal"`)
- [x] 2.5 Write RSpec tests for Registry CRUD, relationship lookup, cluster detection

## 3. Dependency Graph

- [x] 3.1 Implement `Breakdex::Graph` that builds a directed graph from Registry declarations
- [x] 3.2 Implement `upstream(name)` — transitive traversal following depends_on, reads_from, configured_by edges
- [x] 3.3 Implement `downstream(name)` — reverse traversal (what depends on this component)
- [x] 3.4 Implement `blast_radius(target)` — combines downstream + breaks_if declarations, ranked by directness
- [x] 3.5 Implement `cycles` — detects circular dependencies
- [x] 3.6 Write RSpec tests for graph traversal, blast radius ranking, cycle detection

## 4. Contract Registry

- [x] 4.1 Implement `Component#contract` method returning structured hash (name, kind, cluster, owns, reads, writes, controlled_by, failure_modes, safe_change_notes)
- [x] 4.2 Implement `Registry.contracts_reading(target)` and `Registry.contracts_writing(target)`
- [x] 4.3 Implement `Registry.export_contracts` returning JSON-serializable array
- [x] 4.4 Write RSpec tests for contract structure, search, and export

## 5. Architecture Model

- [x] 5.1 Write `lib/breakdex/architecture.rb` — Arsenal cluster (MoveLibrary, ComboSequencer)
- [x] 5.2 Write ReviewEngine cluster (FsrsScheduler, FlashcardReview)
- [x] 5.3 Write FlowGraph cluster (AuraNetwork)
- [x] 5.4 Write Analytics cluster (ProgressDashboard)
- [x] 5.5 Write SyncInfrastructure cluster (AssetSyncEngine, ManagedAlbum)
- [x] 5.6 Write DesignSystem cluster (VisualLanguage)
- [x] 5.7 Write NativeBridge cluster (VideoImport, VideoAlbum, VideoExport, ICloudSync, VisionML, SceneKit3D, AppPaths)
- [x] 5.8 Write Experimental cluster (Lab, Battle)
- [x] 5.9 Write BreakdexSwift legacy module
- [x] 5.10 Write top-level Breakdex system declaration (solves_for, composed_of, measured_by, deploys_to)

## 6. CLI Interface

- [x] 6.1 Implement `breakdex clusters` subcommand with type and component count
- [x] 6.2 Implement `breakdex components` with `--kind` and `--cluster` filters
- [x] 6.3 Implement `breakdex blast-radius <target>` with direct/transitive distinction
- [x] 6.4 Implement `breakdex trace <component>` with upstream/downstream chains
- [x] 6.5 Implement `breakdex contracts` with `--format table|json`
- [x] 6.6 Write RSpec tests for CLI output and exit codes

## 7. Verification Tests

- [x] 7.1 Write RSpec tests that verify route declarations match actual `app_router.dart` patterns (requires FLUTTER_REPO_PATH env var pointing to `~/Desktop/breakdex-flutter`)
- [x] 7.2 Write RSpec tests that verify `file` declarations point to existing files in the Flutter repo
- [x] 7.3 Write RSpec tests that verify table declarations match files in `lib/core/database/tables/`
- [x] 7.4 Run full suite: `bundle exec rspec` — all green (66 examples, 0 failures)

## 8. Final Validation

- [x] 8.1 Run `breakdex clusters` and verify output matches the 8-cluster architecture
- [x] 8.2 Run `breakdex blast-radius moves_table` and verify it returns Arsenal, Review, Flow, Analytics, Sync components
- [x] 8.3 Run `breakdex contracts --format json` and verify valid JSON output
- [x] 8.4 Read `lib/breakdex/architecture.rb` end-to-end — confirm it reads as architecture documentation
