# frozen_string_literal: true

# ╔══════════════════════════════════════════════════════════════════════════════╗
# ║  BREAKDEX — Screen Catalog                                                 ║
# ║                                                                            ║
# ║  All 17 screens in the breakdex-flutter app, declared as Screen DSL nodes. ║
# ║  Organized into two modules:                                               ║
# ║    Tabs   — 5 bottom-nav screens (moves, drill, progress, lab, flow)       ║
# ║    Modals — 12 full-screen modals (no bottom nav)                          ║
# ║                                                                            ║
# ║  Each screen declares its route, data dependencies, interaction surface,   ║
# ║  empty/loading/error states, and semantic Q&A for agent queries.           ║
# ╚══════════════════════════════════════════════════════════════════════════════╝

require_relative "../breakdex"

module Breakdex
  module Screens
    # ── TAB SCREENS ────────────────────────────────────────────────────────
    # These five screens are always visible via the bottom navigation bar.

    module Tabs
      class MoveListScreen < Screen
        purpose "Browsable arsenal of all moves and combos with search, filtering, and view mode toggle"
        semantics "The home screen of the app — the user's complete move library. Supports list and " \
                  "grid layouts persisted via SharedPreferences (key: arsenal_view_mode). Segmented " \
                  "control switches between moves and combos."

        tab :moves
        routes "/moves"

        depends_on   :MoveLibrary, :VideoService
        reads_from   :moves_table, :combos_table, :fsrs_cards_table

        view_modes   :list, :grid
        interaction  :search, :filter_category, :toggle_view_mode,
                     :add_move, :import_from_photos, :segment_moves_combos
        overflow     :sliver_list, container: :custom_scroll_view

        empty_state   "No moves yet — tap + to add your first move"
        loading_state "SliverFillRemaining(Center(CircularProgressIndicator()))"
        error_state   "SliverFillRemaining(Center(Text('Error: $e')))"

        when_state :has_search_no_results, shows: :empty_variant,
                   message: "No moves match your search"

        answers "Where is the main move list?",
                with: "MoveListScreen at /moves — the :moves tab in bottom nav"
        answers "How do I switch between list and grid view?",
                with: "toggle_view_mode interaction; persisted in SharedPreferences key arsenal_view_mode"
        answers "How are moves and combos separated?",
                with: "Segmented control via :segment_moves_combos toggles the arsenal_segment_provider"
      end

      class FlashcardReviewScreen < Screen
        purpose "Interactive spaced-repetition review session with video playback and FSRS rating buttons"
        semantics "The core practice loop. Presents due cards one at a time with video playback. " \
                  "User rates recall quality (again/hard/good/easy) to update FSRS scheduling. " \
                  "Cards without video show a category-colored card with the move name."

        tab :drill
        routes "/drill"

        depends_on   :FsrsScheduler, :MoveLibrary, :VideoService
        reads_from   :moves_table, :combos_table, :fsrs_cards_table
        writes_to    :reviews_table, :fsrs_cards_table
        configured_by :review_card_display_settings_provider

        interaction  :rate_again, :rate_hard, :rate_good, :rate_easy,
                     :play_video, :loop_video, :change_speed

        empty_state "No moves due for review"

        when_state :no_video, shows: :category_color_card,
                   message: "Review card shows move name only, no playback"

        answers "How does the review session work?",
                with: "Cards presented one-at-a-time; user rates again/hard/good/easy to drive FSRS scheduling"
        answers "What happens when there are no due cards?",
                with: "Empty state: 'No moves due for review' — no action available until cards become due"
        answers "What if a move has no video?",
                with: "Falls back to category_color_card — shows move name on a colored background"
      end

      class StatsScreen < Screen
        purpose "Learning analytics dashboard — retention curves, card state distribution, activity timeline"
        semantics "Read-only progress view aggregating review history and FSRS card states into " \
                  "visual charts. Shows streaks, achievement badges, and learning velocity."

        tab :progress
        routes "/progress"

        depends_on :ProgressDashboard
        reads_from :reviews_table, :fsrs_cards_table, :moves_table, :achievements_table

        status :wip

        empty_state "Start reviewing to see your progress"

        answers "Where do I see my learning stats?",
                with: "StatsScreen at /progress — the :progress tab in bottom nav"
        answers "What data feeds the stats screen?",
                with: "Reviews, FSRS card states, moves count, and achievements — all read-only"
      end

      class LabScreen < Screen
        purpose "Sprint-based practice lab — curated move clusters with focused session logging"
        semantics "Experimental workspace for deep practice on specific move subsets. Users create " \
                  "labs, add moves, and log practice entries. Sub-route /lab/:id shows detail view."

        tab :lab
        routes "/lab", "/lab/:id"

        depends_on :Lab
        reads_from :labs_table, :lab_moves_table, :lab_entries_table, :moves_table
        writes_to  :labs_table, :lab_moves_table, :lab_entries_table

        status :wip

        empty_state "No labs yet — create one to start focused practice"

        answers "What is a lab?",
                with: "A curated cluster of moves for focused practice sprints with session logging"
        answers "How do labs relate to the main move library?",
                with: "Labs reference moves from moves_table but track their own entries in lab_entries_table"
      end

      class FlowScreen < Screen
        purpose "Interactive move transition graph — directed aura network with affinity weights"
        semantics "Visual graph of how moves connect to each other via transitions. Nodes are moves, " \
                  "edges are aura links with affinity weights (natural/possible/stretch). Supports " \
                  "multi-select, category clustering, and an inspector panel for edge details."

        tab :flow
        routes "/flow", "/flow/move/:id", "/flow/inspector"

        depends_on :AuraNetwork
        reads_from :aura_links_table, :moves_table, :aura_presets_table
        writes_to  :aura_links_table

        status :partially_wip

        interaction :select_node, :create_link, :multi_select,
                    :category_cluster, :inspector

        answers "What is the flow graph?",
                with: "A directed graph of move transitions — nodes are moves, edges are aura links with affinity weights"
        answers "What interactions does the flow screen support?",
                with: "select_node, create_link, multi_select, category_cluster, and inspector panel"
        answers "What are aura link weights?",
                with: "Three affinity levels: natural (easy transition), possible (moderate), stretch (difficult)"
      end
    end

    # ── MODAL SCREENS ──────────────────────────────────────────────────────
    # Full-screen presentations without bottom navigation.

    module Modals
      class MoveDetailScreen < Screen
        purpose "Single move inspector — video playback, metadata editing, FSRS card state, review history"
        semantics "Full-screen detail view for one move. Shows video player, editable name/category/notes, " \
                  "current FSRS scheduling state, and review history timeline. Supports archive and delete."

        modal true
        routes "/moves/move/:id"

        reads_from :moves_table, :fsrs_cards_table, :reviews_table

        interaction :play_video, :edit_name, :edit_category,
                    :edit_notes, :archive, :delete

        answers "Where do I see a single move's details?",
                with: "MoveDetailScreen at /moves/move/:id — a modal over the move list"
        answers "Can I edit a move from its detail screen?",
                with: "Yes — name, category, and notes are all editable inline"
      end

      class ComboDetailScreen < Screen
        purpose "Combo inspector — ordered move sequence with video playback and reordering"
        semantics "Full-screen detail view for one combo. Shows the ordered list of constituent moves " \
                  "with video playback and allows reordering, adding, or removing moves."

        modal true
        routes "/moves/combo/:id"

        reads_from :combos_table, :combo_moves_table, :moves_table

        interaction :play_video, :edit_name, :reorder_moves,
                    :add_move, :remove_move

        answers "Where do I see a combo's details?",
                with: "ComboDetailScreen at /moves/combo/:id — a modal over the move list"
        answers "How are moves ordered in a combo?",
                with: "Moves are stored in combo_moves_table with a sort_order column; reorderable via drag"
      end

      class CreateComboScreen < Screen
        purpose "Combo builder — name, select moves, set order, save"
        semantics "Modal form for creating or editing a combo. Reads available moves from moves_table, " \
                  "writes the combo and its ordered move list to combos_table and combo_moves_table."

        modal true
        routes "/create-combo", "/edit-combo/:id"

        reads_from :moves_table
        writes_to  :combos_table, :combo_moves_table

        interaction :name_combo, :add_moves, :reorder, :save

        answers "How do I create a combo?",
                with: "CreateComboScreen at /create-combo — name it, add moves, drag to reorder, save"
        answers "Can I edit an existing combo?",
                with: "Yes — same screen at /edit-combo/:id pre-populated with the existing combo data"
      end

      class BattleScreen < Screen
        purpose "Competitive practice mode — round-based scoring of random moves"
        semantics "Experimental battle mode where users are presented random moves and rate their " \
                  "execution. Results are stored in battle_results_table for session review."

        modal true
        routes "/battle"

        reads_from :moves_table
        writes_to  :battle_results_table

        status :wip

        interaction :start_battle, :rate_move, :end_battle

        answers "What is battle mode?",
                with: "A competitive practice mode with round-based random move challenges and self-scoring"
        answers "Is battle mode complete?",
                with: "No — status is :wip; basic flow exists but scoring and history are incomplete"
      end

      class VideoEditorScreen < Screen
        purpose "Video trimming and export with share sheet integration"
        semantics "Native-bridged video editor using AVFoundation export. Users can trim clips " \
                  "and export or share them. Depends on the iOS VideoExport plugin."

        modal true
        routes "/video-editor"

        depends_on :NativeBridge_VideoExport

        interaction :trim, :export, :share

        answers "How do I trim a video?",
                with: "VideoEditorScreen at /video-editor — trim handles on the timeline, then export or share"
        answers "What native code powers the video editor?",
                with: "NativeBridge::VideoExport plugin using AVAssetExportSession on iOS"
      end

      class MoveAnalysisScreen < Screen
        purpose "AI-powered pose detection overlay on move videos"
        semantics "Experimental screen using the Vision framework via NativeBridge::VisionML to " \
                  "detect body poses in move videos and overlay skeletal visualization."

        modal true
        routes "/move-analysis"

        depends_on :NativeBridge_VisionML

        status :experimental

        interaction :pose_detection, :overlay_view

        answers "What is move analysis?",
                with: "Experimental pose detection overlay using Vision framework on move videos"
        answers "Is move analysis production-ready?",
                with: "No — status is :experimental; depends on VisionML plugin which is also experimental"
      end

      class AuthScreen < Screen
        purpose "Authentication flow — Clerk/Supabase sign-in for cloud sync"
        semantics "Modal auth screen for signing in via Clerk or Supabase. Required for cloud sync " \
                  "features. When offline, cached credentials allow skipping re-authentication."

        modal true
        routes "/auth"

        depends_on :Clerk_Supabase_auth

        when_state :offline, message: "Cached credentials, no re-auth needed"

        answers "How does authentication work?",
                with: "AuthScreen at /auth — Clerk/Supabase sign-in; cached credentials work offline"
        answers "Is auth required to use the app?",
                with: "No — auth is only needed for cloud sync features; local-only mode works without it"
      end

      class SettingsScreen < Screen
        purpose "App configuration — theme, font, accent color, sync providers, category management"
        semantics "Central settings hub accessed from the app bar. Configures visual preferences " \
                  "(theme, font, accent color), sync provider setup, and custom category management. " \
                  "All values persisted via SharedPreferences."

        modal true
        routes "/settings"

        configured_by :shared_preferences

        interaction :theme, :font, :accent_color, :sync, :categories

        answers "Where are app settings?",
                with: "SettingsScreen at /settings — modal accessible from the app bar"
        answers "What can I configure in settings?",
                with: "Theme (light/dark), font, accent color, sync providers, and custom move categories"
      end

      class SyncProvidersScreen < Screen
        purpose "Cloud sync provider configuration — enable/disable iCloud, Google Drive"
        semantics "Sub-settings screen for managing cloud sync backends. Users can enable or disable " \
                  "individual providers and configure provider-specific options."

        modal true
        routes "/settings/sync-providers"

        reads_from :sync_providers_table
        writes_to  :sync_providers_table

        interaction :enable_icloud, :enable_gdrive, :configure_provider

        answers "How do I set up cloud sync?",
                with: "SyncProvidersScreen at /settings/sync-providers — toggle iCloud or Google Drive"
        answers "Can I use multiple sync providers?",
                with: "Yes — providers are independently configurable in sync_providers_table"
      end

      class SyncStatusScreen < Screen
        purpose "Sync operation monitor — view in-flight and failed sync operations with retry"
        semantics "Read-mostly dashboard showing current sync operations, their status, and asset " \
                  "copy state. Failed operations can be retried from this screen."

        modal true
        routes "/settings/sync-status"

        reads_from :sync_operations_table, :asset_copies_table

        interaction :view_operations, :retry_failed

        answers "How do I check sync status?",
                with: "SyncStatusScreen at /settings/sync-status — shows all operations and their state"
        answers "What if a sync operation fails?",
                with: "Failed operations appear in the list with a retry button to re-attempt"
      end

      class FreeSpaceScreen < Screen
        purpose "Storage management — delete local video copies to reclaim device space"
        semantics "Utility screen showing how much local storage is consumed by video assets. " \
                  "Users can selectively delete local copies of cloud-backed assets to free space."

        modal true
        routes "/settings/free-space"

        reads_from :asset_manifest_table, :asset_copies_table

        interaction :delete_local_copies, :view_storage

        answers "How do I free up storage?",
                with: "FreeSpaceScreen at /settings/free-space — delete local copies of cloud-synced videos"
        answers "Is it safe to delete local copies?",
                with: "Yes if cloud sync is configured — assets can be re-downloaded from the cloud provider"
      end

      class RecentlyDeletedScreen < Screen
        purpose "Soft-delete recovery — restore or permanently delete archived moves"
        semantics "Shows moves that have been archived (soft-deleted). Users can restore them back " \
                  "to the active library or permanently delete them. Permanent deletion is irreversible."

        modal true
        routes "/settings/recently-deleted"

        reads_from :moves_table
        writes_to  :moves_table

        interaction :restore, :permanent_delete

        when_state :empty_trash, message: "No recently deleted moves"

        answers "Where do deleted moves go?",
                with: "RecentlyDeletedScreen at /settings/recently-deleted — archived moves live here"
        answers "Can I recover a deleted move?",
                with: "Yes — :restore returns it to the active library; :permanent_delete is irreversible"
      end
    end
  end
end
