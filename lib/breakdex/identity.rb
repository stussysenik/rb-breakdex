# frozen_string_literal: true

require_relative "../breakdex"

module Breakdex
  # ╔══════════════════════════════════════════════════════════════════════════════╗
  # ║  IDENTITY — The Meta-Purpose Layer                                         ║
  # ║                                                                            ║
  # ║  "This isn't just an app. It's a memory machine AND a movement journal.    ║
  # ║   Every feature, every table, every animation serves one of these facets." ║
  # ╚══════════════════════════════════════════════════════════════════════════════╝

  module Identity
    class MemoryMachine < System
      purpose "The scientific side — FSRS scheduling, retention modeling, honest mastery tracking"

      semantics "Breakdex as a memory machine treats breakdancing moves as knowledge " \
                "to be retained over time. It models human forgetting curves, schedules " \
                "reviews at optimal intervals, and tracks mastery through three honest " \
                "states (NEW → LEARNING → MASTERY). No vanity metrics — if you forgot " \
                "a move, the system says so."

      depends_on :FsrsScheduler, :FlashcardReview, :ProgressDashboard
      reads_from :fsrs_cards_table, :reviews_table, :achievements_table, :milestones_table
      configured_by :fsrs_config, :review_session_provider

      answers "how does breakdex help me remember moves?",
        with: "FSRS 2.0 algorithm models forgetting curves — schedules reviews " \
              "at the point where you're about to forget, keeping retention at 85%"

      answers "what is the mastery system?",
        with: "Three states: NEW (never reviewed), LEARNING (reviewing, interval < 21 days), " \
              "MASTERY (graduated, stable long-term memory). FSRS state machine drives transitions."

      answers "how accurate is the scheduling?",
        with: "FSRS 2.0 models stability (days until 85% retention) and difficulty (0-10). " \
              "Motor skills decay slower than vocabulary — desiredRetention set to 0.85."

      invariant "Mastery states must be honest — derived from FSRS, never manually inflated",
        enforced_by: :fsrs_service

      invariant "Review history is immutable — snapshots entity identity at review time",
        enforced_by: :reviews_table_snapshots

      invariant "Every reviewable entity gets an FSRS card on first review, not on creation",
        enforced_by: :fsrs_cards_dao_ensure_card

      when_state :no_reviews,
        shows: :empty_progress,
        message: "Start reviewing to see your progress — the memory model needs data"

      when_state :all_mastered,
        shows: :celebration,
        message: "All moves at mastery — maintenance reviews will keep them there"

      when_state :long_absence,
        shows: :overdue_cards,
        message: "Cards have decayed — FSRS recalculates intervals based on actual elapsed time"
    end

    class MovementJournal < System
      purpose "The creative side — video-first documentation, combo sequencing, flow graph exploration"

      semantics "Breakdex as a movement journal treats breakdancing as a personal " \
                "vocabulary of physical expression. Each move is captured on video, " \
                "combos encode choreographic thinking, and the flow graph maps how " \
                "moves connect into sequences. The lab is where you plan practice sprints " \
                "and the battle mode tests what you know under pressure."

      depends_on :MoveLibrary, :ComboSequencer, :AuraNetwork, :Lab, :Battle
      reads_from :moves_table, :combos_table, :aura_links_table, :labs_table
      configured_by :video_service, :native_video_import_plugin

      answers "how does breakdex capture my practice?",
        with: "Video-first — every move can have a video recording. Moves compose " \
              "into combos (ordered sequences). The flow graph maps transition " \
              "affinities between moves (natural/possible/stretch)."

      answers "what is the flow graph?",
        with: "A directed graph of move-to-move transitions with affinity weights. " \
              "Each edge says 'from move A, you can transition to move B with affinity X'. " \
              "Natural flows easily, possible is doable, stretch is challenging."

      answers "what are labs for?",
        with: "Sprint containers — pick moves, set a goal (idea → attempting → landed → clean), " \
              "log video entries per session. Labs focus practice on specific skills."

      invariant "Video paths stored as relative, resolved to absolute at read time",
        enforced_by: :video_path_resolver

      invariant "Move names are unique (case-insensitive) across moves AND combos",
        enforced_by: :sqlite_trigger

      when_state :no_video,
        shows: :placeholder_thumbnail,
        message: "Move is valid without video — captures the name and category, reviewable immediately"

      when_state :no_combos,
        shows: :empty_combos_tab,
        message: "No combos yet — combos compose moves into sequences"

      when_state :no_flow_links,
        shows: :empty_graph,
        message: "No transitions mapped yet — add links between moves to build the flow graph"
    end

    class BreakdexIdentity < System
      purpose "The product identity — what breakdex IS, who it's for, what makes it different"

      semantics "Breakdex is a video-first spaced-repetition practice engine for breakdancers. " \
                "Part memory machine (FSRS scheduling, retention modeling, honest mastery tracking), " \
                "part movement journal (video capture, combo sequencing, flow graph exploration). " \
                "Built offline-first for a single user who takes their practice seriously."

      depends_on :MemoryMachine, :MovementJournal, :VisualLanguage, :AssetSyncEngine

      answers "what is breakdex?",
        with: "A pocket video database that turns breakdancing practice into a " \
              "spaced-repetition learning system — part memory machine, part movement journal"

      answers "who is breakdex for?",
        with: "Breakdancers who want to remember and connect their moves over time. " \
              "Solo practitioners who take practice seriously enough to track it."

      answers "what problem does breakdex solve?",
        with: "Remembering and connecting moves over weeks and months. No notebook, " \
              "Instagram save folder, or YouTube playlist handles the combination of " \
              "video capture, spaced repetition, and transition mapping."

      answers "what makes breakdex different?",
        with: "Video-first (not text-first), FSRS-powered (not simple intervals), " \
              "offline-first (not cloud-dependent), with a flow graph for move transitions " \
              "that no other practice tool offers."

      answers "what do I need to build a new screen?",
        with: { route: "GoRouter path in app_router.dart",
                assignment: "tab (bottom nav) or modal (full-screen)",
                data: "reads_from tables via DAO → Provider → Screen chain",
                tokens: "DesignTokens::ColorSystem, Typography, Spacing, Depth",
                states: "empty_state, loading_state, error_state (AsyncValue.when pattern)",
                pattern: "SliverFillRemaining for empty/loading/error, StreamProvider for data",
                verify: "breakdex verify after adding (checks route exists)" }

      answers "what do I need to add a new table?",
        with: { drift: "Dart table class in core/database/tables/",
                dao: "DAO class in core/database/daos/",
                provider: "Riverpod Provider in providers/ or core/providers/",
                migration: "Increment schema version in database.dart",
                sync: "Add SyncAware concern if cloud-synced",
                dsl: "Table node in data_stores.rb with columns, semantics, answers" }

      invariant "Offline-first — the app must be fully functional without network",
        enforced_by: :drift_sqlite_local_storage

      invariant "Video-first — storage cost accepted for learning quality",
        enforced_by: :content_addressed_asset_manifest

      invariant "Single-user — no real-time collaboration, no shared state",
        enforced_by: :local_database_architecture

      invariant "Honest mastery — FSRS-driven states, never manually inflated",
        enforced_by: :learning_state_from_fsrs_state

      when_state :first_launch,
        shows: :empty_arsenal,
        message: "Welcome — tap + to add your first breakdancing move",
        allows: [:add_move, :import_from_photos, :record_video]

      when_state :offline,
        shows: :fully_functional,
        message: "Everything works offline — sync happens when connectivity returns",
        allows: [:all_features],
        blocks: [:cloud_sync, :auth_refresh]
    end
  end
end
