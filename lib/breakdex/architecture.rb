# frozen_string_literal: true

# ╔══════════════════════════════════════════════════════════════════════════════╗
# ║  BREAKDEX — Architecture Model                                             ║
# ║                                                                            ║
# ║  A pocket video database that turns breakdancing practice into a           ║
# ║  spaced-repetition learning system. This file models the entire system     ║
# ║  architecture as a Ruby DSL — readable by humans, parseable by agents.     ║
# ║                                                                            ║
# ║  Two repos:                                                                ║
# ║    breakdex-flutter  (Flutter/Dart)  — active product, v1.1.0+3           ║
# ║    breakdex          (Swift/SwiftUI) — ancestor, Stage 1 complete          ║
# ║                                                                            ║
# ║  Spine: Riverpod providers → Drift SQLite → GoRouter → Flutter screens    ║
# ╚══════════════════════════════════════════════════════════════════════════════╝

require_relative "../breakdex"

module Breakdex
  # ── TOP-LEVEL SYSTEM ──────────────────────────────────────────────────────

  class BreakdexApp < System
    purpose "Video-first spaced-repetition practice engine for breakdancers"

    depends_on  :flutter, :dart, :drift_sqlite, :riverpod, :go_router, :fsrs_algorithm
    depends_on  :avfoundation, :photos_ui, :icloud_drive, :vision_framework, :scenekit

    configured_by :settings_screen, :theme_providers, :shared_preferences,
                  :sync_providers_config, :network_policy

    validated_by :flutter_test, :maestro_e2e, :rspec_architecture

    breaks_if :drift_migration_fails, :provider_graph_cycle, :fsrs_algorithm_changes

    status :production
  end

  # ── SPINE: Arsenal ──────────────────────────────────────────────────────

  module Arsenal
    class MoveLibrary < Feature
      purpose "CRUD for breakdancing moves with video attachment"

      depends_on   :moves_dao, :video_service, :native_video_import_plugin
      reads_from   :moves_table, :fsrs_cards_table, :combos_table
      writes_to    :moves_table
      renders_with :move_list_screen, :move_detail_screen, :video_player_widget
      edited_by    :add_move_flow, :video_editor_screen, :settings_categories
      configured_by :view_mode_provider, :search_query_provider, :arsenal_segment_provider

      routes "/moves", "/moves/move/:id"

      breaks_if    :moves_table_schema_changes, :video_path_resolver_breaks,
                   :drift_migration_fails
      validated_by :moves_dao_test, :maestro_navigation_flow

      safe_change  "UI layout changes in move_list_screen are isolated — no other screen imports it"
      failure_mode "Empty state if database connection fails on startup"
    end

    class ComboSequencer < Feature
      purpose "Ordered sequences of moves with transition visualization"

      depends_on   :combos_dao, :combo_moves_dao, :MoveLibrary
      reads_from   :combos_table, :combo_moves_table, :moves_table
      writes_to    :combos_table, :combo_moves_table
      renders_with :combo_detail_screen, :create_combo_screen, :combo_timeline_view
      touches      :aura_links_table

      routes "/moves/combo/:id", "/create-combo"

      breaks_if    :combo_moves_join_changes, :move_deletion_without_cascade
      validated_by :combos_dao_test

      safe_change  "Combo timeline view is a self-contained widget"
      failure_mode "Broken if move deleted without cascade cleanup"
    end
  end

  # ── SPINE: Review Engine ────────────────────────────────────────────────

  module ReviewEngine
    class FsrsScheduler < Service
      purpose "FSRS 2.0 spaced-repetition scheduling algorithm"

      depends_on   :fsrs_library
      reads_from   :fsrs_cards_table
      writes_to    :fsrs_cards_table, :reviews_table
      configured_by :review_session_provider, :filtered_review_moves_provider

      breaks_if    :fsrs_library_upgrade_changes_algorithm,
                   :fsrs_cards_schema_changes,
                   :entity_type_polymorphism_breaks

      failure_mode "Algorithm version mismatch corrupts scheduling — wrong due dates for all cards"
      safe_change  "Internal algorithm parameters are encapsulated in fsrs_service.dart"
    end

    class FlashcardReview < Feature
      purpose "Interactive flashcard session with video playback and FSRS rating"

      depends_on   :FsrsScheduler, :Arsenal_MoveLibrary, :video_service
      reads_from   :moves_table, :combos_table, :fsrs_cards_table
      writes_to    :reviews_table, :fsrs_cards_table
      renders_with :flashcard_review_screen, :video_player_widget,
                   :celebration_overlay, :state_pill
      configured_by :review_card_display_settings_provider

      routes "/drill"

      breaks_if    :fsrs_scheduler_breaks, :reviewable_item_polymorphism_changes,
                   :category_filter_logic_changes
      validated_by :maestro_review_full_cycle

      failure_mode "FSRS calculation error → wrong due dates propagate to all future reviews"
      safe_change  "Celebration overlay is cosmetic — no data path"
    end
  end

  # ── PLUGIN: Flow Graph ──────────────────────────────────────────────────

  module FlowGraph
    class AuraNetwork < Feature
      purpose "Directed graph of move transitions with affinity weights (natural/possible/stretch)"

      depends_on   :aura_dao, :moves_dao
      reads_from   :aura_links_table, :moves_table, :aura_presets_table
      writes_to    :aura_links_table, :aura_presets_table
      renders_with :flow_screen, :move_graph_provider, :category_cluster_provider

      routes "/flow", "/flow/move/:id", "/flow/inspector"

      breaks_if    :aura_links_schema_changes, :move_id_format_changes
      validated_by :aura_dao_test, :maestro_flow_clarity

      status :partially_wip

      safe_change  "Graph visualization is isolated from data writes"
      failure_mode "Graph rendering performance degrades with many nodes (>200)"
    end
  end

  # ── ISLAND: Analytics ───────────────────────────────────────────────────

  module Analytics
    class ProgressDashboard < Feature
      purpose "Learning analytics — retention curves, card state distribution, activity timeline"

      depends_on   :reviews_dao, :fsrs_cards_dao, :moves_dao
      reads_from   :reviews_table, :fsrs_cards_table, :moves_table,
                   :achievements_table, :milestones_table
      writes_to    :achievements_table, :milestones_table
      renders_with :stats_screen, :move_analysis_screen
      configured_by :stats_bundle_provider

      routes "/progress", "/move-analysis"

      breaks_if    :review_schema_changes, :fsrs_state_enum_changes
      validated_by :stats_bundle_provider_tests

      safe_change  "Stats display formatting is read-only — safe to modify without regression risk"
      failure_mode "Stale data if provider cache doesn't invalidate after review writes"
    end
  end

  # ── CROSS-CUTTING: Sync Infrastructure ──────────────────────────────────

  module SyncInfrastructure
    class AssetSyncEngine < Service
      purpose "Content-addressed multi-provider cloud sync with manifest reconciliation"

      depends_on   :cloud_provider_interface, :asset_hash_service,
                   :manifest_serializer, :supabase_client
      reads_from   :moves_table, :combos_table, :reviews_table,
                   :sync_log_table, :asset_manifest_table
      writes_to    :moves_table, :combos_table, :reviews_table,
                   :sync_operations_table, :asset_manifest_table, :asset_copies_table
      configured_by :network_policy, :background_sync_manager,
                    :sync_connectivity_trigger_provider

      breaks_if    :manifest_format_changes, :cloud_provider_api_changes,
                   :content_hash_algorithm_changes, :supabase_migration_fails
      validated_by :asset_hash_service_test, :integrity_verifier_test,
                   :manifest_serializer_test, :network_policy_test,
                   :safety_guard_test, :tombstone_cleaner_test

      failure_mode "Manifest corruption → requires full re-sync from cloud"
      failure_mode "Supabase migration failure → sync writes silently fail"
      safe_change  "Add new fields to manifest — backward compatible if old fields preserved"
    end

    class ManagedAlbum < Service
      purpose "iOS Photos.app album lifecycle for video assets"

      depends_on   :video_album_plugin
      reads_from   :moves_table
      writes_to    :moves_table
      touches      :ios_photos_app

      platform :ios
      language :swift
      file     "ios/Runner/VideoAlbumPlugin.swift"

      breaks_if    :photos_framework_api_changes, :album_plugin_channel_mismatch

      failure_mode "Album orphaned if app uninstalled — videos remain in Photos.app"
    end
  end

  # ── CROSS-CUTTING: Design System ────────────────────────────────────────

  module DesignSystem
    class VisualLanguage < Theme
      purpose "Tokenized design system — colors, spacing, typography, depth, theme switching"

      configured_by :theme_setting_provider, :accent_color_provider,
                    :learning_state_colors_provider

      renders_with :every_screen

      breaks_if    :color_token_names_change, :font_asset_missing,
                   :theme_builder_logic_changes

      safe_change  "Adding new tokens is safe — existing tokens are stable contracts"
      failure_mode "Missing font asset → fallback to system font (ugly but functional)"
    end
  end

  # ── PLUGIN: Native iOS Bridge ───────────────────────────────────────────

  module NativeBridge
    class VideoImport < Plugin
      purpose "AVFoundation video capture and PHPicker import"
      platform :ios
      language :swift
      file     "ios/Runner/NativeVideoImportPlugin.swift"
      depends_on :av_foundation, :ph_picker
      touches    :video_service, :add_move_flow
    end

    class VideoAlbum < Plugin
      purpose "Managed Photos.app album lifecycle"
      platform :ios
      language :swift
      file     "ios/Runner/VideoAlbumPlugin.swift"
      depends_on :photos_framework
      touches    :managed_album_reconciliation_service
    end

    class VideoExport < Plugin
      purpose "AVFoundation video encoding and export"
      platform :ios
      language :swift
      file     "ios/Runner/VideoExportPlugin.swift"
      depends_on :av_asset_export_session
      touches    :video_editor_screen, :share_sheet
    end

    class ICloudSync < Plugin
      purpose "iCloud Drive document sync"
      platform :ios
      language :swift
      file     "ios/Runner/iCloudSyncPlugin.swift"
      depends_on :icloud_drive
      touches    :icloud_setup_service
    end

    class VisionML < Plugin
      purpose "Pose detection via Vision framework"
      platform :ios
      language :swift
      file     "ios/Runner/VisionMLPlugin.swift"
      depends_on :vision_framework
      touches    :move_analysis_screen
      status     :experimental
    end

    class SceneKit3D < Plugin
      purpose "3D pose visualization via SceneKit"
      platform :ios
      language :swift
      file     "ios/Runner/SceneKit3DPlugin.swift"
      depends_on :scenekit
      touches    :scene_3d_view_widget
      status     :experimental
    end

    class AppPaths < Plugin
      purpose "Platform-specific path resolution"
      platform :ios
      language :swift
      file     "ios/Runner/AppPathsPlugin.swift"
      touches  :app_storage_paths_service
    end
  end

  # ── ISLAND: Experimental ────────────────────────────────────────────────

  module Experimental
    class Lab < Feature
      purpose "Sprint planning and research groups — curated move clusters with session logging"

      depends_on  :moves_dao, :labs_dao
      reads_from  :labs_table, :lab_moves_table, :lab_entries_table, :moves_table
      writes_to   :labs_table, :lab_moves_table, :lab_entries_table

      routes "/lab", "/lab/:id"
      status :wip

      safe_change "Largely self-contained — minimal downstream impact"
    end

    class Battle < Feature
      purpose "Competitive practice mode with round-based scoring"

      depends_on :moves_dao
      reads_from :moves_table, :battle_results_table
      writes_to  :battle_results_table

      routes "/battle"
      status :wip

      safe_change "Fully isolated — no other feature depends on battle results"
    end
  end

  # ── ANCESTOR: Swift Prototype ───────────────────────────────────────────

  class BreakdexSwift < System
    purpose "Original native iOS prototype — architectural ancestor, superseded by Flutter rewrite"

    depends_on  :swiftui, :core_data
    configured_by :info_plist

    status :stage_1_complete, :superseded_by_flutter

    safe_change "Read-only historical reference — no active development"
    failure_mode "N/A — not deployed"
  end
end
