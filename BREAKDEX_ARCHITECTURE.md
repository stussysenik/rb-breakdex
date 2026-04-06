# Breakdex — Repo Architecture as a Solvable Problem

> Two repositories. One product thesis. A pocket video database that turns breakdancing practice into a spaced-repetition learning system.

---

## 1. Repo Thesis

Breakdex is a mobile-first practice engine for breakdancers. It solves the problem of *remembering and connecting moves over time* — something no notebook, Instagram save folder, or YouTube playlist handles well. The system captures video of individual moves, organizes them into combos, schedules review sessions using a spaced-repetition algorithm (FSRS 2.0), and maps move-to-move transitions in a flow graph.

Two repositories implement this thesis at different maturity levels:

- **breakdex** (Swift/SwiftUI) — the original native iOS prototype. Offline-only, zero dependencies outside Apple frameworks, 4-tab navigation, Core Data persistence. Stage 1 complete.
- **breakdex-flutter** (Flutter/Dart) — the production rewrite. Expanded to 5 tabs, 20 database tables, cloud sync (Supabase + Google Drive + iCloud), native Swift plugins for video/ML/3D, a scientific workbench (Python/Julia/Lisp), automated release pipeline, and E2E testing. Version 1.1.0+3.

The Flutter app is the active product. The Swift app is the ancestor — architecturally simpler, useful for understanding the original design intent.

What makes this nontrivial: the system must handle video files (large, slow to sync), memory-model scheduling (FSRS state machines with stability/difficulty tracking), a graph data structure (move transitions with affinity weights), and multi-provider cloud sync (content-addressed assets with manifest reconciliation) — all offline-first on a mobile device.

---

## 2. Startup Problem Statement

**For breakdancers to improve, they need to:**
1. Record and organize their move vocabulary (video-first, not text-first)
2. Remember what they've learned over weeks/months (spaced repetition)
3. Discover how moves connect into sequences (transition mapping)
4. Track their progress honestly (analytics, not vanity metrics)

**Subproblems the system must solve:**

| Subproblem | Constraint | Breakdex's Approach |
|---|---|---|
| Video capture and storage | Large files, mobile storage limits | Content-addressed assets, managed Photos album, on-demand download |
| Move scheduling | Must model human memory decay | FSRS 2.0 algorithm with stability/difficulty/due tracking |
| Combo sequencing | Moves have order and transitions | Junction table with `positionInSequence`, aura links with affinity |
| Cloud sync | Multiple providers, offline-first, conflict resolution | Manifest-based sync, SHA256 hashing, tombstone cleanup |
| Progress visibility | Must not lie about mastery | Three honest states: NEW → LEARNING → MASTERY with FSRS-driven transitions |
| Graph exploration | Move-to-move relationships are non-trivial | Directed graph with affinity weights (natural/possible/stretch) |

**Tradeoffs the system makes:**
- Offline-first over real-time collaboration (single-user product)
- Video-first over text-first (storage cost accepted for learning quality)
- FSRS over simple intervals (complexity accepted for better retention modeling)
- Flutter over native Swift (cross-platform reach over maximum iOS integration, compensated with native Swift plugins)
- SQLite (Drift) over Firestore (type safety and offline-first over cloud-native)

---

## 3. System Spine

The central connective tissue of breakdex-flutter is a **Riverpod provider graph** sitting between a **Drift SQLite database** and **SwiftUI-like declarative screens**.

```
┌─────────────────────────────────────────────────┐
│                   GoRouter                       │
│         5-tab StatefulShellRoute                 │
│   /moves  /drill  /progress  /lab  /flow         │
└────────┬────────────────────────────┬────────────┘
         │                            │
    ┌────▼────┐                  ┌────▼────┐
    │ Screens │◄────watches──────│Providers│
    │ (Flutter│                  │(Riverpod│
    │  widgets)                  │  100+)  │
    └─────────┘                  └────┬────┘
                                      │
                          ┌───────────┼───────────┐
                          │           │           │
                     ┌────▼──┐  ┌────▼────┐ ┌────▼────┐
                     │ DAOs  │  │Services │ │  Sync   │
                     │(Drift)│  │(FSRS,   │ │ Engine  │
                     │       │  │ Video,  │ │(Manifest│
                     │       │  │ Auth)   │ │ +Assets)│
                     └───┬───┘  └────┬────┘ └────┬────┘
                         │           │           │
                    ┌────▼───────────▼───────────▼────┐
                    │     SQLite (Drift ORM)           │
                    │     20 tables, schema v14        │
                    │     Documents/breakdex.db        │
                    └────────────────┬─────────────────┘
                                     │
                              ┌──────▼──────┐
                              │ Native Swift│
                              │  Plugins    │
                              │ (Video,     │
                              │  Photos,    │
                              │  iCloud,    │
                              │  Vision,    │
                              │  SceneKit)  │
                              └─────────────┘
```

**What composes the product:** Screens → Providers → DAOs/Services → Database + Native Plugins  
**What controls the experience:** GoRouter (navigation), FSRS service (scheduling), Settings service (preferences), Sync engine (cloud state)  
**Root orchestration:** `main.dart` startup sequence → ProviderScope → MaterialApp.router  
**Global state lives in:** `providers.dart` (~800 lines, 100+ providers), SharedPreferences (user settings), SQLite (all domain data)  
**Cross-cutting rules:** Video path resolution (relative↔absolute), content hashing (SHA256), learning state enum (NEW/LEARNING/MASTERY), review rating enum (AGAIN/HARD/GOOD/EASY)

---

## 4. Cluster Map

### Cluster 1: Arsenal (Move & Combo Library)
- **Purpose:** CRUD for moves and combos with video attachment
- **Owned responsibilities:** Move creation, video import/trim, combo sequencing, search/filter, archive/restore
- **Main files:** `features/move_list/`, `features/move_detail/`, `features/combo_detail/`, `features/create_combo/`, `features/video_editor/`
- **Upstream:** Database (moves, combos, combo_moves tables), Video service, Native video plugins
- **Downstream:** Review system (provides reviewable entities), Flow graph (provides nodes), Stats (provides counts)
- **Type:** Core spine — everything else depends on moves existing

### Cluster 2: Review Engine (FSRS Scheduling)
- **Purpose:** Spaced-repetition scheduling and flashcard review sessions
- **Owned responsibilities:** Card state machine (New→Learning→Review→Relearning), due date calculation, review recording, session management
- **Main files:** `features/flashcard_review/`, `core/services/fsrs_service.dart`, `core/database/tables/fsrs_cards.dart`, `core/database/tables/reviews.dart`
- **Upstream:** Arsenal (reviewable moves/combos), FSRS library (`fsrs: ^2.0.1`)
- **Downstream:** Stats (review history), Progress (mastery counts), Achievements
- **Type:** Core spine — the learning algorithm is the product's reason to exist

### Cluster 3: Flow Graph (Transition Mapping)
- **Purpose:** Directed graph of move-to-move transitions with affinity weights
- **Owned responsibilities:** Aura link CRUD, graph visualization, category clustering, multi-select, inspector panel
- **Main files:** `features/flow/`, `core/database/tables/aura_links.dart`, `core/database/tables/aura_presets.dart`
- **Upstream:** Arsenal (moves as nodes), Database (aura_links table)
- **Downstream:** Combo creation (suggested transitions), Stats (connection counts)
- **Type:** Plugin — adds graph intelligence on top of the move library. Partially WIP.

### Cluster 4: Analytics & Progress
- **Purpose:** Learning analytics, retention curves, activity tracking
- **Owned responsibilities:** Stats aggregation, card state distribution, daily review counts, streak tracking, retention modeling
- **Main files:** `features/stats/`, `features/move_analysis/`, achievement/milestone tables
- **Upstream:** Review engine (review history), Arsenal (move counts), FSRS cards (state data)
- **Downstream:** Settings (export), Achievements
- **Type:** Island — reads from everything, writes to nothing except its own analytics tables

### Cluster 5: Sync Infrastructure
- **Purpose:** Multi-provider cloud sync with content-addressed assets
- **Owned responsibilities:** Manifest serialization, asset hashing (SHA256), upload/download orchestration, conflict resolution, tombstone cleanup, space management, integrity verification
- **Main files:** `core/sync/` (17 files), `core/services/sync_service.dart`, `supabase/migrations/`
- **Upstream:** Database (all tables via sync log), Native plugins (iCloud, Google Drive), Supabase (auth + storage)
- **Downstream:** All domain data (sync writes back to local DB), Settings (sync status display)
- **Type:** Cross-cutting layer — touches every table, every provider, and multiple native plugins

### Cluster 6: Design System & Theme
- **Purpose:** Tokenized visual language — colors, spacing, typography, theme switching
- **Owned responsibilities:** Color tokens (light/dark/mono/state), spacing scale, font families (5 fonts), Material theme builder, accent color customization
- **Main files:** `core/design/` (colors.dart, spacing.dart, typography.dart, theme.dart, depth.dart), `providers/theme_providers.dart`
- **Upstream:** SharedPreferences (persisted theme choice)
- **Downstream:** Every screen and widget
- **Type:** Cross-cutting layer

### Cluster 7: Native iOS Bridge
- **Purpose:** Swift plugins for capabilities Flutter cannot do natively
- **Owned responsibilities:** Video import (AVFoundation), Photos album management, video export/encoding, iCloud Drive sync, Vision ML pose detection, SceneKit 3D visualization
- **Main files:** `ios/Runner/*.swift` (8 plugins), corresponding Dart service wrappers in `core/services/`
- **Upstream:** Flutter platform channel calls
- **Downstream:** Video service, Sync engine, Move analysis
- **Type:** Plugin — provides native capabilities to the Flutter layer

### Cluster 8: Lab & Battle (Experimental)
- **Purpose:** Research/planning space (Lab) and competitive practice mode (Battle)
- **Owned responsibilities:** Lab groups, session entries, battle rounds, scoring
- **Main files:** `features/lab/`, `features/battle/`, lab/battle database tables
- **Upstream:** Arsenal (moves)
- **Downstream:** Minimal — largely self-contained
- **Type:** Island — experimental features, explicitly marked WIP

---

## 5. Ruby-English DSL

```ruby
class Breakdex < MobileProduct
  solves_for       :breakdancers, :movement_practitioners
  product_type     :video_first_learning_engine
  operating_model  :offline_first, :single_user, :optional_cloud_sync

  depends_on       :flutter, :dart, :drift_sqlite, :riverpod, :go_router, :fsrs_algorithm
  native_depends   :avfoundation, :photos_ui, :icloud_drive, :vision_framework, :scenekit

  composed_of      :arsenal, :review_engine, :flow_graph, :analytics,
                   :sync_infrastructure, :design_system, :native_bridge, :lab_and_battle

  controlled_by    :settings_screen, :theme_providers, :shared_preferences,
                   :sync_providers_config, :network_policy

  measured_by      :fsrs_retention_curves, :daily_review_counts, :card_state_distribution,
                   :maestro_e2e_flows, :flutter_unit_tests

  deploys_to       :ios_app_store  # primary
  releases_via     :semantic_release, :github_actions, :conventional_commits
end


# ── SPINE: Arsenal ──────────────────────────────────────────────

module Arsenal
  class MoveLibrary < Feature
    purpose          "CRUD for breakdancing moves with video attachment"

    depends_on       :moves_dao, :video_service, :native_video_import_plugin
    reads_from       :moves_table, :fsrs_cards_table, :combos_table
    writes_to        :moves_table, :reviews_table
    renders_with     :move_list_screen, :move_detail_screen, :video_player_widget
    edited_by        :add_move_flow, :video_editor_screen, :settings_categories
    configured_by    :view_mode_provider, :search_query_provider, :arsenal_segment_provider

    routes           "/moves", "/moves/move/:id"
    breaks_if        :moves_table_schema_changes, :video_path_resolver_breaks,
                     :drift_migration_fails
    validated_by     :moves_dao_test, :maestro_navigation_flow
  end

  class ComboSequencer < Feature
    purpose          "Ordered sequences of moves with transition visualization"

    depends_on       :combos_dao, :combo_moves_dao, :move_library
    reads_from       :combos_table, :combo_moves_table, :moves_table
    writes_to        :combos_table, :combo_moves_table
    renders_with     :combo_detail_screen, :create_combo_screen, :combo_timeline_view
    touches          :aura_links_table  # suggested transitions

    routes           "/moves/combo/:id", "/create-combo"
    breaks_if        :combo_moves_join_changes, :move_deletion_without_cascade
    validated_by     :combos_dao_test
  end
end


# ── SPINE: Review Engine ────────────────────────────────────────

module ReviewEngine
  class FsrsScheduler < Service
    purpose          "FSRS 2.0 spaced-repetition scheduling"

    depends_on       :fsrs_library  # fsrs: ^2.0.1
    reads_from       :fsrs_cards_table
    writes_to        :fsrs_cards_table, :reviews_table
    configured_by    :review_session_provider, :filtered_review_moves_provider

    state_machine    "New → Learning → Review → Relearning"
    ratings          [:again, :hard, :good, :easy]
    tracks           :stability, :difficulty, :due_date, :reps, :lapses

    breaks_if        :fsrs_library_upgrade_changes_algorithm,
                     :fsrs_cards_schema_changes,
                     :entity_type_polymorphism_breaks
  end

  class FlashcardReview < Feature
    purpose          "Interactive flashcard session with video playback"

    depends_on       :fsrs_scheduler, :arsenal, :video_service
    reads_from       :moves_table, :combos_table, :fsrs_cards_table
    writes_to        :reviews_table, :fsrs_cards_table
    renders_with     :flashcard_review_screen, :video_player_widget,
                     :celebration_overlay, :state_pill
    configured_by    :review_card_display_settings_provider

    routes           "/drill"
    breaks_if        :fsrs_scheduler_breaks, :reviewable_item_polymorphism_changes,
                     :category_filter_logic_changes
    validated_by     :maestro_review_full_cycle
  end
end


# ── PLUGIN: Flow Graph ──────────────────────────────────────────

module FlowGraph
  class AuraNetwork < Feature
    purpose          "Directed graph of move transitions with affinity weights"

    depends_on       :aura_dao, :moves_dao
    reads_from       :aura_links_table, :moves_table, :aura_presets_table
    writes_to        :aura_links_table, :aura_presets_table
    renders_with     :flow_screen, :move_graph_provider, :category_cluster_provider

    affinities       [:natural, :possible, :stretch]
    modes            [:whole_network, :single_move_focus, :category_cluster]

    routes           "/flow", "/flow/move/:id", "/flow/inspector"
    breaks_if        :aura_links_schema_changes, :move_id_format_changes
    validated_by     :aura_dao_test, :maestro_flow_clarity

    status           :partially_wip  # combo nodes planned but not shipped
  end
end


# ── ISLAND: Analytics ───────────────────────────────────────────

module Analytics
  class ProgressDashboard < Feature
    purpose          "Learning analytics and retention visualization"

    depends_on       :reviews_dao, :fsrs_cards_dao, :moves_dao
    reads_from       :reviews_table, :fsrs_cards_table, :moves_table,
                     :achievements_table, :milestones_table
    writes_to        :achievements_table, :milestones_table
    renders_with     :stats_screen, :move_analysis_screen

    tracks           :card_state_distribution, :response_quality_distribution,
                     :retention_curves, :daily_review_timeline, :streaks

    routes           "/progress", "/move-analysis"
    breaks_if        :review_schema_changes, :fsrs_state_enum_changes
    validated_by     :stats_bundle_provider_tests
  end
end


# ── CROSS-CUTTING: Sync ────────────────────────────────────────

module SyncInfrastructure
  class AssetSyncEngine < Service
    purpose          "Content-addressed multi-provider cloud sync"

    depends_on       :cloud_provider_interface, :asset_hash_service,
                     :manifest_serializer, :supabase_client
    reads_from       :all_domain_tables, :sync_log_table, :asset_manifest_table
    writes_to        :all_domain_tables, :sync_operations_table,
                     :asset_manifest_table, :asset_copies_table

    providers        [:google_drive, :icloud_drive, :supabase_storage]
    strategy         :manifest_first_then_binary_assets
    conflict_model   :last_write_wins_with_tombstones
    hashing          :sha256_content_addressed

    controlled_by    :network_policy, :background_sync_manager,
                     :sync_connectivity_trigger_provider

    breaks_if        :manifest_format_changes, :cloud_provider_api_changes,
                     :content_hash_algorithm_changes, :supabase_migration_fails
    validated_by     :asset_hash_service_test, :integrity_verifier_test,
                     :manifest_serializer_test, :network_policy_test,
                     :safety_guard_test, :tombstone_cleaner_test
  end

  class ManagedAlbum < Service
    purpose          "iOS Photos.app album lifecycle for video assets"

    depends_on       :video_album_plugin  # Swift native
    reads_from       :moves_table  # managed_album_asset_id field
    writes_to        :moves_table  # asset ID tracking
    touches          :ios_photos_app

    breaks_if        :photos_framework_api_changes, :album_plugin_channel_mismatch
  end
end


# ── CROSS-CUTTING: Design System ───────────────────────────────

module DesignSystem
  class VisualLanguage < Theme
    purpose          "Tokenized design system for consistent UI"

    tokens           :colors, :spacing, :depth, :typography
    fonts            [:inter, :outfit, :poppins, :space_mono, :jetbrains_mono]
    modes            [:light, :dark]
    state_colors     [:new_green, :learning_amber, :mastery_blue]

    configured_by    :theme_setting_provider, :accent_color_provider,
                     :learning_state_colors_provider
    persisted_in     :shared_preferences

    renders_with     :every_screen  # cross-cutting
    breaks_if        :color_token_names_change, :font_asset_missing,
                     :theme_builder_logic_changes
  end
end


# ── PLUGIN: Native iOS Bridge ──────────────────────────────────

module NativeBridge
  class VideoImport < Plugin
    purpose          "AVFoundation video capture and import"
    platform         :ios
    language         :swift
    file             "ios/Runner/NativeVideoImportPlugin.swift"
    wraps            :av_foundation, :ph_picker
    called_by        :video_service, :add_move_flow
  end

  class VideoAlbum < Plugin
    purpose          "Managed Photos.app album lifecycle"
    platform         :ios
    language         :swift
    file             "ios/Runner/VideoAlbumPlugin.swift"
    wraps            :photos_framework
    called_by        :managed_album_reconciliation_service
  end

  class VideoExport < Plugin
    purpose          "AVFoundation video encoding and export"
    platform         :ios
    language         :swift
    file             "ios/Runner/VideoExportPlugin.swift"
    wraps            :av_asset_export_session
    called_by        :video_editor_screen, :share_sheet
  end

  class ICloudSync < Plugin
    purpose          "iCloud Drive document sync"
    platform         :ios
    language         :swift
    file             "ios/Runner/iCloudSyncPlugin.swift"
    wraps            :icloud_drive
    called_by        :icloud_setup_service
  end

  class VisionML < Plugin
    purpose          "Pose detection via Vision framework"
    platform         :ios
    language         :swift
    file             "ios/Runner/VisionMLPlugin.swift"
    wraps            :vision_framework
    called_by        :move_analysis_screen
    status           :experimental
  end

  class SceneKit3D < Plugin
    purpose          "3D pose visualization"
    platform         :ios
    language         :swift
    file             "ios/Runner/SceneKit3DPlugin.swift"
    wraps            :scenekit
    called_by        :scene_3d_view_widget
    status           :experimental
  end
end


# ── ISLAND: Experimental Features ──────────────────────────────

module Experimental
  class Lab < Feature
    purpose          "Sprint planning and research groups for moves"
    status           :wip
    routes           "/lab", "/lab/:id"
    depends_on       :moves_dao, :labs_dao
    reads_from       :labs_table, :lab_moves_table, :lab_entries_table, :moves_table
    writes_to        :labs_table, :lab_moves_table, :lab_entries_table
  end

  class Battle < Feature
    purpose          "Competitive practice mode with round scoring"
    status           :wip
    routes           "/battle"
    depends_on       :moves_dao
    reads_from       :moves_table, :battle_results_table
    writes_to        :battle_results_table
  end
end


# ── ANCESTOR: Swift Prototype ───────────────────────────────────

class BreakdexSwift < MobileProduct
  purpose          "Original native iOS prototype — architectural ancestor"
  repo             "github.com/stussysenik/breakdex"
  language         :swift
  framework        :swiftui
  storage          :core_data
  dependencies     :zero_external  # pure Apple frameworks

  composed_of      :add_move_view, :breaking_arsenal_view,
                   :create_combo_view, :review_view

  entities         [:move, :review, :combo, :combo_move]
  design_system    :ibm_plex_mono, :ibm_design_colors
  state_management :swiftui_native  # @State, @FetchRequest, @Environment

  status           :stage_1_complete
  superseded_by    :breakdex_flutter

  notable          "No external dependencies. No backend. No sync. " \
                   "Pure offline iOS app. Useful for understanding original design intent."
end
```

---

## 6. Dependency Graph in English

### Schema → API → UI Chains

- **If you change the `moves` table schema** → update `MovesDao`, `MoveRepository`, every provider that watches moves, `MoveListScreen`, `MoveDetailScreen`, `FlashcardReviewScreen`, `FlowScreen`, `StatsScreen`, sync manifest serializer, and all move-related tests.
- **If you change the `fsrs_cards` table schema** → update `FsrsCardsDao`, `FsrsService`, `FlashcardReviewScreen`, `StatsScreen` (card state counts), `ReviewView` providers, and sync serializer.
- **If you change the `reviews` table schema** → update `ReviewsDao`, `FlashcardReviewScreen` (write path), `StatsScreen` (read path), `MoveAnalysisScreen`, sync serializer, and `review_constraints_test.dart`.
- **If you change the `aura_links` table schema** → update `AuraDao`, `FlowScreen`, `moveGraphProvider`, `ComboDetailScreen` (transition suggestions), and `aura_dao_test.dart`.
- **If you change the `combos` / `combo_moves` tables** → update `CombosDao`, `ComboDetailScreen`, `CreateComboScreen`, `FlashcardReviewScreen` (combo review), `MoveListScreen` (combo count), sync serializer.

### Config → Feature Behavior

- **If you change `SharedPreferences` keys** → check `SettingsService`, `ThemeProviders`, `VideoPlaybackPreferencesProviders`, `ReviewCardDisplayProviders`, view mode persistence in Arsenal.
- **If you change `network_policy.dart`** → sync timing, retry behavior, and WiFi-only logic all shift. Check `BackgroundSyncManager`, `ManifestSyncService`, `SyncConnectivityTriggerProvider`.
- **If you change `cloud_provider.dart` interface** → both `GDriveProvider` and `ICloudProvider` must update. `AssetSyncEngine` calls through this interface.

### Routes → Components → Data Loaders

- **`/moves`** → `MoveListScreen` → watches `_movesStreamProvider` → `MovesDao.watchAll()` → `moves` table
- **`/drill`** → `FlashcardReviewScreen` → watches `filteredReviewMovesProvider` → joins `moves` + `fsrs_cards` tables
- **`/progress`** → `StatsScreen` → watches `statsBundleProvider` → aggregates `reviews` + `fsrs_cards` + `moves`
- **`/flow`** → `FlowScreen` → watches `moveGraphProvider` → reads `aura_links` + `moves` tables
- **`/lab`** → `LabScreen` → watches labs DAO → reads `labs` + `lab_moves` + `lab_entries` tables
- **`/settings`** → `SettingsScreen` → reads/writes `SharedPreferences` + triggers sync operations

### Stores → Subscribers

- **`databaseProvider`** → every DAO provider → every repository → every feature screen
- **`sharedPreferencesProvider`** → theme providers, playback prefs, display settings, view mode
- **`authStateProvider`** → sync service, sync status, settings screen auth section
- **`connectivityServiceProvider`** → sync connectivity trigger, background sync manager, network policy

### Design System → Layout → Components

- **`core/design/colors.dart`** → `theme.dart` → MaterialApp theme → every widget
- **`core/design/typography.dart`** → text styles used in every screen
- **`core/design/spacing.dart`** → padding/margin tokens used across layouts
- **`learningStateColorsProvider`** → `StatePill`, `FlashcardReviewScreen`, `MoveListScreen`, `StatsScreen`

### Auth → Admin → Sync

- **`authServiceProvider`** → `authStateProvider` → `syncServiceProvider` → `manifestSyncTriggerProvider`
- **If auth breaks** → sync stops, cloud features disabled, settings shows logged-out state
- **If Supabase migration fails** → sync writes fail, manifest upload breaks, cloud data inconsistent

### Background Jobs → State Changes

- **`manifestSyncTriggerProvider`** → debounced (5s) manifest upload on any metadata change
- **`syncConnectivityTriggerProvider`** → retry pending sync on network restore
- **`managedAlbumLifecycleProvider`** → reconcile Photos album on move archive/delete
- **`backgroundSyncManager`** → coordinates foreground/background asset uploads

### Integrations → Domain Logic

- **Supabase** → auth (user session), storage (video assets), database (sync state) → affects every sync operation
- **Google Drive** → `GDriveSetupService` → `CloudProvider` interface → `AssetSyncEngine` → move/combo data
- **iCloud Drive** → `iCloudSyncPlugin` (Swift) → `ICloudSetupService` → `CloudProvider` interface → asset sync
- **Photos.app** → `VideoAlbumPlugin` (Swift) → `ManagedAlbumReconciliationService` → move video lifecycle
- **Vision Framework** → `VisionMLPlugin` (Swift) → `MoveAnalysisScreen` → pose detection (experimental)

---

## 7. Component / Contract Registry

### Core Entities

| Name | Kind | Owns | Reads | Writes | Controlled By | Failure Modes | Safe-Change Notes |
|---|---|---|---|---|---|---|---|
| `Move` | entity | name, video, learning state, category, content hash | — | — | Arsenal screens, Settings categories | Orphaned video files if deletion skips cleanup | Add nullable columns freely; renaming columns requires migration |
| `Combo` | entity | name, ordered moves, active video | Move references via ComboMove | — | Create Combo screen | Broken if move deleted without cascade | Junction table makes reordering safe |
| `FsrsCard` | entity | stability, difficulty, due, reps, lapses, state | Move or Combo (polymorphic via entityId+entityType) | — | FSRS service only | State corruption if algorithm changes mid-session | Polymorphic key (entityId, entityType) is the contract |
| `Review` | entity | rating, timestamp, snapshot fields | Move or Combo (nullable FKs) | — | Flashcard review screen | Immutable after creation — snapshot fields prevent FK orphaning | Append-only table; schema expansion is safe |
| `AuraLink` | entity | from→to move IDs, affinity, notes | Two moves | — | Flow screen | Orphaned links if move deleted | Composite PK (fromMoveId, toMoveId) prevents duplicates |

### Screens

| Name | Kind | Owns | Reads | Writes | Controlled By | Failure Modes | Safe-Change Notes |
|---|---|---|---|---|---|---|---|
| `MoveListScreen` | route `/moves` | View mode, search query, segment selection | moves, combos, fsrs_cards | — | arsenal_segment_provider, view_mode_provider | Empty state if DB connection fails | UI-only changes are safe; provider changes ripple |
| `FlashcardReviewScreen` | route `/drill` | Session state, current card index | moves, combos, fsrs_cards, reviews | reviews, fsrs_cards | review_session_provider, filtered_review_moves_provider | FSRS calculation error → wrong due dates | Most complex screen (~1000 lines); test thoroughly |
| `StatsScreen` | route `/progress` | — | reviews, fsrs_cards, moves, achievements | achievements, milestones | stats_bundle_provider | Stale data if provider cache doesn't invalidate | Read-only for core data; safe to modify display logic |
| `FlowScreen` | route `/flow` | Graph layout, selection state | aura_links, moves | aura_links | move_graph_provider, flow_visualization_mode_provider | Graph rendering performance with many nodes | Visualization is isolated from data writes |
| `SettingsScreen` | route `/settings` | — | SharedPreferences, sync status, auth state | SharedPreferences, sync triggers | Multiple settings providers | Theme change requires hot restart in some cases | Settings are isolated; sub-screens are independent |

### Services

| Name | Kind | Owns | Reads | Writes | Controlled By | Failure Modes | Safe-Change Notes |
|---|---|---|---|---|---|---|---|
| `FsrsService` | service | Algorithm state | fsrs_cards | fsrs_cards, reviews | fsrs library (external) | Algorithm version mismatch corrupts scheduling | Do not change FSRS parameters without migration |
| `VideoService` | service | Playback coordination | moves (video paths) | — | video_playback_preferences_provider | File not found (path resolution failure) | Path resolver is the critical dependency |
| `AssetSyncEngine` | service | Sync orchestration | all domain tables, sync_log, asset_manifest | all domain tables, sync_operations | network_policy, background_sync_manager | Manifest corruption → full re-sync needed | Most complex service; change with full test coverage |
| `VideoPathResolver` | service | Path cache | Documents directory | — | Initialized in main.dart | Null if not initialized before first use | Singleton initialized once at startup |
| `AuthService` | service | User session | Supabase auth state | — | Supabase client config | Token expiry → silent logout → sync stops | Auth changes cascade to all sync features |

### Sync Components

| Name | Kind | Owns | Reads | Writes | Controlled By | Failure Modes | Safe-Change Notes |
|---|---|---|---|---|---|---|---|
| `ManifestSerializer` | service | JSON format | All domain entities | manifest JSON | Asset sync engine | Format change breaks all existing synced devices | Versioned format — add fields, don't remove |
| `AssetHashService` | service | SHA256 hashing | File bytes | content_hash on moves | Sync engine | Hash collision (theoretical) | Algorithm change requires full re-hash migration |
| `IntegrityVerifier` | service | FK validation | All tables | — | Sync engine (pre/post sync) | Silent data corruption if skipped | Run after every sync operation |
| `SafetyGuard` | service | Backup/restore | Database file | Backup file | Migration runner | Backup disk full → no safety net | Always check disk space before backup |
| `TombstoneCleaner` | service | Deleted entity cleanup | sync_log, cloud assets | Cloud deletions | Background sync | Premature cleanup → data loss on other devices | Conservative: only clean after confirmed cloud delete |

---

## 8. Change Surface Map

### High-Risk: Requires Cross-System Checking

| Change | Must Also Check |
|---|---|
| **Any Drift table schema change** | Migration script, all DAOs for that table, all providers watching that DAO, sync manifest serializer, all tests referencing that table |
| **FSRS algorithm parameters** | Existing card states, migration path for in-flight reviews, stats calculations |
| **Manifest serializer format** | All synced devices, backward compatibility, cloud storage format |
| **Cloud provider interface** | Both GDrive and iCloud implementations, sync engine, auth flow |
| **GoRouter route paths** | Deep links, tab index mapping, back navigation, Maestro E2E flows |
| **Learning state enum values** | Database values, UI state pills, stats aggregation, FSRS mapping, sync serializer |
| **Review rating enum values** | FSRS algorithm input, review table values, stats calculations |

### Medium-Risk: Check Neighbors

| Change | Must Also Check |
|---|---|
| **Provider dependency changes** | Downstream providers that watch it, screens that consume it |
| **Video path format** | VideoPathResolver, sync engine (path vs hash), managed album reconciliation |
| **Settings preference keys** | SettingsService, all providers reading that key, default value handling |
| **Native Swift plugin API** | Dart-side method channel calls, platform version guards, error handling |
| **Design token values** | All screens (visual regression), theme builder, state pill colors |

### Safe in Isolation

| Change | Why Safe |
|---|---|
| **Screen layout/UI within a single feature** | Screens are isolated behind their route; no other screen imports them |
| **Stats display formatting** | Read-only from core data; only visual output changes |
| **Celebration overlay / animation** | Cosmetic, no data path |
| **WIP badge text** | Label-only, no logic coupling |
| **Test files** | No production code depends on tests |
| **Scientific workbench** | Completely separate (Python/Julia/Lisp), no Flutter dependency |
| **Documentation files** | No runtime effect (though release script updates them) |

### Looks Global

| Item | Scope |
|---|---|
| `providers.dart` (~800 lines) | Provides every DAO, service, and cross-cutting provider. Changing provider wiring affects the whole app. |
| `main.dart` startup sequence | Database init, migration runner, error handlers. Failure here = app won't launch. |
| `database.dart` | Drift database definition. Schema version changes trigger migration for all users. |
| `app_router.dart` | All routes. Adding/removing routes affects navigation globally. |
| `theme.dart` | Material theme applied to every screen via MaterialApp. |

### Looks Legacy / Transitional

| Item | Evidence |
|---|---|
| `legacy_asset_migration.dart` | Converts old absolute video paths to content-addressed. Will be removable once all users migrate. |
| `video_path_resolver.dart` (relative↔absolute conversion) | Exists because DB stores relative paths but filesystem needs absolute. Transitional complexity from the path migration. |
| The entire Swift repo (`breakdex`) | Superseded by Flutter rewrite. Architecturally simpler, useful as historical reference only. |

### Externally Coupled

| Item | External System |
|---|---|
| Supabase client | Supabase cloud (auth, storage, DB). API changes or outages affect sync. |
| Google Drive API | Google APIs. OAuth token refresh, quota limits, API deprecation risk. |
| iCloud Drive plugin | Apple's iCloud infrastructure. iOS version changes may break entitlements. |
| FSRS library (`fsrs: ^2.0.1`) | External Dart package. Algorithm updates change scheduling behavior. |
| Photos.app album | Apple Photos framework. iOS permission model changes affect album access. |
| semantic-release pipeline | npm ecosystem. Plugin version changes can break release automation. |

---

## 9. Product / Identity Layer

Breakdex is a **personal learning engine for physical practice**, not a social network, not a video sharing platform, not a marketplace.

**Point of view:** Practice is memory work. Breakdancing moves are a vocabulary that decays without review. The product treats moves like language flashcards — capture them, schedule their review, map their connections, track mastery honestly.

**What it optimizes for:**
- **Retention over collection.** The FSRS scheduler is the core — it exists to prevent the "I learned this but forgot it" problem. The product does not optimize for adding the most moves; it optimizes for remembering the moves you have.
- **Video-first over text-first.** Breakdancing is physical. Text descriptions of moves are lossy. Video is the primary artifact.
- **Honest progress over flattering progress.** Three states (New/Learning/Mastery) with FSRS-driven transitions. No fake mastery. WIP features are explicitly labeled WIP.
- **Offline-first over cloud-first.** The practice happens in a gym, not at a desk. The app must work without internet. Cloud sync is additive, not required.
- **Graph thinking over list thinking.** The Flow module treats moves as nodes in a transition graph. This models how breakdancing actually works — moves connect to other moves through transitions (freezes, power moves, footwork flow).

**Product planes:**
1. **Capture Plane** — Record and organize video of moves/combos
2. **Review Plane** — FSRS-scheduled flashcard sessions
3. **Graph Plane** — Move transition mapping and flow discovery
4. **Analytics Plane** — Retention curves, activity tracking, mastery distribution

**Growth model:** Single-user, no social features, no content marketplace. Growth would come from word-of-mouth in the breaking community and App Store discovery. The scientific workbench (Python/Julia/Lisp) suggests the developer is also using the product to research learning science.

**Identity evolution (Swift → Flutter):**
The Swift prototype was a minimal viable product — 4 tabs, offline-only, no algorithm, no graph, no sync. The Flutter rewrite expanded every dimension: proper FSRS scheduling, multi-provider sync, native plugins for professional video handling, analytics, flow graph, lab/battle experiments, automated release pipeline. The product grew from "video flashcards" to "practice intelligence engine."

---

## 10. Build / Ship Notes

### How It Runs

**Development:**
```
flutter pub get
flutter pub run build_runner build  # generates Drift .g.dart files
flutter run                         # or: flowdeck build + run (per CLAUDE.md)
```

**iOS-specific:**
- Native Swift plugins require Xcode build
- CocoaPods for native dependencies
- Minimum iOS deployment target configured in Xcode
- iCloud entitlement required for iCloud sync
- Photos permission required for managed album

### How It Is Validated

| Layer | Tool | What It Checks |
|---|---|---|
| Unit tests | `flutter test` | DAOs, providers, services, sync components (~25 test files) |
| E2E tests | Maestro | Navigation, review cycle, video import, flow, settings, stress tests |
| Performance | `inp-measure.sh` + Maestro | Scroll performance, interaction latency |
| Type safety | Dart analyzer + Drift codegen | Compile-time SQL safety, type checking |
| Commit format | commitlint + husky | Conventional commits enforced pre-push |

### How It Is Deployed

| Step | Tool | What Happens |
|---|---|---|
| Commit to `main` | Developer | Triggers GitHub Actions |
| Semantic analysis | semantic-release | Parses conventional commits → determines version bump |
| Version update | semantic-release-pub | Updates `pubspec.yaml` version and build number |
| Metadata refresh | `update_release_metadata.cjs` | Updates README, VISION, ROADMAP, TECHSTACK, PROGRESS, hyperdata-ledger |
| Changelog | @semantic-release/changelog | Generates CHANGELOG.md |
| Git artifacts | @semantic-release/git | Commits updated files |
| GitHub release | @semantic-release/github | Creates draft release with tag |
| App Store | Manual (implied) | Xcode archive → App Store Connect (no fastlane config found) |

### Operational Constraints

- **Database migrations are irreversible for users.** Schema v14 means 14 migration steps. Each must be backward-compatible or have a safety backup (which `SafetyGuard` provides).
- **Video storage can fill device.** `SpaceManager` and `FreeSpaceScreen` exist to manage this.
- **Sync is eventually consistent.** Manifest-first approach means metadata syncs before video files. `OnDemandDownloader` handles lazy asset fetch.
- **Native plugins are iOS-only.** Android gets Flutter-only fallbacks where they exist (some features may be iOS-exclusive).
- **FSRS state is per-device until sync.** If a user reviews on one device before sync completes, the review may conflict on the other device.

---

## 11. Evidence Summary

| Section | Grounded In |
|---|---|
| Repo Thesis | `README.md`, `VISION.MD`, `pubspec.yaml` (version 1.1.0+3), `PROGRESS.MD` |
| Problem Statement | `ROADMAP.MD` (goals), FSRS integration (`fsrs: ^2.0.1` in pubspec), sync architecture (`core/sync/` 17 files) |
| System Spine | `main.dart` (startup), `core/providers.dart` (800+ lines), `core/navigation/app_router.dart`, `core/database/database.dart` |
| Arsenal Cluster | `features/move_list/`, `features/move_detail/`, `features/combo_detail/`, `features/create_combo/`, `features/video_editor/` |
| Review Engine Cluster | `features/flashcard_review/` (~1000 lines), `core/services/fsrs_service.dart`, `core/database/tables/fsrs_cards.dart` |
| Flow Graph Cluster | `features/flow/flow_screen.dart` (~700 lines), `core/database/tables/aura_links.dart`, WIP badges in UI |
| Analytics Cluster | `features/stats/stats_screen.dart`, `features/move_analysis/`, achievement/milestone tables |
| Sync Cluster | `core/sync/` (17 files), `supabase/migrations/` (7 files), `core/services/sync_service.dart` |
| Design System | `core/design/` (colors.dart, spacing.dart, typography.dart, theme.dart, depth.dart) |
| Native Bridge | `ios/Runner/*.swift` (8 plugin files), corresponding Dart wrappers in `core/services/` |
| Dependency Graph | `core/providers.dart` provider dependency chains, `core/database/tables/` FK relationships, `app_router.dart` route→screen mappings |
| Component Registry | Individual DAO files in `core/database/daos/`, service files in `core/services/`, screen files in `features/` |
| Change Surface | Drift migration system in `database.dart`, provider wiring in `providers.dart`, route config in `app_router.dart` |
| Product Identity | `VISION.MD` (mission), `ROADMAP.MD` (priorities), `PROGRESS.MD` (honest WIP labeling), `docs/hyperdata-ledger.md` |
| Build/Ship | `.releaserc.yml`, `scripts/update_release_metadata.cjs`, `package.json` (semantic-release), `.maestro/` (E2E), `test/` (unit) |
| Swift Ancestor | `github.com/stussysenik/breakdex` — SwiftUI, Core Data, 4 entities, IBM Plex Mono design system, zero external deps |

---

*Generated from evidence in `breakdex-flutter` (Flutter, active) and `breakdex` (Swift, ancestor). Claims traced to actual files, tables, routes, and configurations. Inferences marked where evidence was indirect.*
