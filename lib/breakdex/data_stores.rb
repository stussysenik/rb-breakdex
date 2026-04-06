# frozen_string_literal: true

require_relative "../breakdex"

module Breakdex
  module DataStores
    # ╔══════════════════════════════════════════════════════════════════════════╗
    # ║  Data Stores — Drift SQLite Schema (v14)                               ║
    # ║                                                                        ║
    # ║  Every table in the breakdex-flutter database, declared as a Table     ║
    # ║  DSL node with full column schemas, indexes, foreign keys, triggers,   ║
    # ║  and semantic annotations.                                             ║
    # ║                                                                        ║
    # ║  Concern patterns (semantic annotations, not Ruby modules):            ║
    # ║                                                                        ║
    # ║  SyncAware —                                                           ║
    # ║    Mutations are logged to sync_log. Two-phase sync: metadata first,   ║
    # ║    then video binary. Depends on SyncDao for change tracking.          ║
    # ║    Tables: MovesTable, CombosTable                                     ║
    # ║                                                                        ║
    # ║  Archivable —                                                          ║
    # ║    Soft-delete via archived_at timestamp + archive_reason. Archived    ║
    # ║    rows are excluded from default queries but retained for sync and    ║
    # ║    history. Reversible — unarchive clears both fields.                 ║
    # ║    Tables: MovesTable                                                  ║
    # ║                                                                        ║
    # ║  ContentAddressed —                                                    ║
    # ║    Carries a content_hash (SHA-256) that uniquely identifies the       ║
    # ║    logical content. Used for deduplication, sync conflict resolution,  ║
    # ║    and manifest reconciliation. Hash changes → new version.            ║
    # ║    Tables: MovesTable, CombosTable                                     ║
    # ║                                                                        ║
    # ║  Polymorphic —                                                         ║
    # ║    Uses entity_id + entity_type to reference rows in multiple tables.  ║
    # ║    No true FK — resolved at the DAO layer. Type enum constrains       ║
    # ║    valid targets.                                                      ║
    # ║    Tables: FsrsCardsTable                                              ║
    # ╚══════════════════════════════════════════════════════════════════════════╝

    # ── 1. MovesTable ──────────────────────────────────────────────────────────

    class MovesTable < Table
      purpose "Stores every breakdancing move in the arsenal with video attachment and learning state"

      semantics "Moves are the atomic unit of the breakdancer's arsenal. Every other entity " \
                "(combos, reviews, FSRS cards, aura links, achievements) depends on moves " \
                "existing. A move without a video is valid — it represents intent to learn."

      primary_key :id

      columns do
        id                      :text, not_null: true
        name                    :text, not_null: true, min_length: 1
        learning_state          :text, not_null: true, default: "NEW",
                                       enum: %i[NEW LEARNING MASTERY]
        category                :text, not_null: true, default: "default"
        video_path              :text, nullable: true
        original_video_name     :text, nullable: true
        managed_album_asset_id  :text, nullable: true, since: :v13
        managed_album_filename  :text, nullable: true, since: :v13
        managed_album_name      :text, nullable: true, since: :v13
        archived_at             :datetime, nullable: true, since: :v14
        archive_reason          :text, nullable: true, since: :v14
        notes                   :text, nullable: true, since: :v11
        content_hash            :text, nullable: true, since: :v10
        created_at              :datetime, not_null: true, default: :now
      end

      trigger :moves_name_unique_insert,
              "Enforces case-insensitive name uniqueness on INSERT (SQLite lacks partial unique indexes)"
      trigger :moves_name_unique_update,
              "Enforces case-insensitive name uniqueness on UPDATE"

      concern :SyncAware, :Archivable, :ContentAddressed

      depends_on  :moves_dao, :video_service
      writes_to   :sync_log_table
      breaks_if   :drift_migration_fails, :name_uniqueness_trigger_dropped

      answers "What moves does the breakdancer know?",
              with: "SELECT * FROM moves WHERE archived_at IS NULL"
      answers "Which moves have no video yet?",
              with: "SELECT * FROM moves WHERE video_path IS NULL AND archived_at IS NULL"
      answers "How many moves are in each learning state?",
              with: "SELECT learning_state, COUNT(*) FROM moves GROUP BY learning_state"

      when_state :no_video,
                 shows: :placeholder_thumbnail,
                 message: "Move is valid — renders with placeholder, reviews without playback"
      when_state :archived,
                 shows: :hidden_from_default_queries,
                 message: "Move excluded from arsenal, reviews, and combos but retained for history and sync"
      when_state :no_content_hash,
                 shows: :pending_hash_computation,
                 message: "Legacy move created before v10 — hash computed on next edit or sync"
    end

    # ── 2. CombosTable ─────────────────────────────────────────────────────────

    class CombosTable < Table
      purpose "Named sequences of moves representing practiced combinations"

      semantics "A combo is an ordered chain of moves the breakdancer performs together. " \
                "Combos are reviewable entities — they get their own FSRS cards and appear " \
                "in flashcard sessions alongside individual moves."

      primary_key :id

      columns do
        id           :text, not_null: true
        name         :text, not_null: true, min_length: 1
        notes        :text, nullable: true, since: :v11
        active_video_path :text, nullable: true
        content_hash :text, nullable: true, since: :v10
      end

      trigger :combos_name_unique_insert,
              "Enforces case-insensitive name uniqueness on INSERT"
      trigger :combos_name_unique_update,
              "Enforces case-insensitive name uniqueness on UPDATE"

      concern :SyncAware, :ContentAddressed

      depends_on :combos_dao
      reads_from :combo_moves_table, :moves_table
      writes_to  :sync_log_table
      breaks_if  :combo_moves_join_integrity, :name_uniqueness_trigger_dropped

      answers "What combos has the breakdancer built?",
              with: "SELECT * FROM combos"
      answers "Which combos include a specific move?",
              with: "SELECT c.* FROM combos c JOIN combo_moves cm ON c.id = cm.combo_id WHERE cm.move_id = ?"

      when_state :no_video,
                 shows: :generated_thumbnail_from_first_move,
                 message: "Combo has no dedicated video — thumbnail derived from first move in sequence"
    end

    # ── 3. ComboMovesTable ─────────────────────────────────────────────────────

    class ComboMovesTable < Table
      purpose "Join table linking combos to their ordered move sequences"

      semantics "Each row is one step in a combo's sequence. The sequence_index determines " \
                "playback order. This is the bridge between the combo entity and individual " \
                "moves — delete a move and the cascade removes it from all combos."

      primary_key :id

      columns do
        id             :text, not_null: true
        sequence_index :int, not_null: true
        combo_id       :text, not_null: true
        move_id        :text, not_null: true
      end

      foreign_key :combo_id, references: :combos
      foreign_key :move_id,  references: :moves

      trigger :combo_moves_unique,
              "Prevents duplicate (combo_id, move_id, sequence_index) tuples"

      depends_on :combo_moves_dao
      reads_from :moves_table, :combos_table
      breaks_if  :cascade_delete_disabled, :sequence_index_gaps

      answers "What moves are in this combo, in order?",
              with: "SELECT m.* FROM combo_moves cm JOIN moves m ON cm.move_id = m.id WHERE cm.combo_id = ? ORDER BY cm.sequence_index"
      answers "How many combos reference a given move?",
              with: "SELECT COUNT(DISTINCT combo_id) FROM combo_moves WHERE move_id = ?"
    end

    # ── 4. FsrsCardsTable ──────────────────────────────────────────────────────

    class FsrsCardsTable < Table
      purpose "FSRS 2.0 spaced-repetition card state for every reviewable entity"

      semantics "One card per reviewable entity (move or combo). The FSRS algorithm reads " \
                "stability, difficulty, and due date to schedule the next review. This is " \
                "the beating heart of the learning system — corrupted cards mean wrong " \
                "scheduling for the entire practice."

      primary_key :entity_id, :entity_type

      columns do
        entity_id   :text, not_null: true
        entity_type :text, not_null: true, default: "move",
                           enum: %i[move combo]
        stability   :real, not_null: true, default: 0.0,
                           semantics: "Days until 85% retention probability"
        difficulty  :real, not_null: true, default: 0.0,
                           semantics: "0-10 scale, higher = harder to recall"
        due         :datetime, not_null: true, default: :now
        last_review :datetime, nullable: true
        reps        :int, not_null: true, default: 0
        lapses      :int, not_null: true, default: 0
        fsrs_state  :int, not_null: true, default: 0,
                          enum: { 0 => :new, 1 => :learning, 2 => :review, 3 => :relearning }
      end

      index :idx_fsrs_cards_due, [:due]
      index :idx_fsrs_cards_type_due, %i[entity_type due]

      concern :Polymorphic

      depends_on :fsrs_cards_dao, :fsrs_service
      reads_from :moves_table, :combos_table
      breaks_if  :entity_type_enum_changes, :fsrs_algorithm_version_mismatch,
                 :orphaned_entity_id

      answers "What is due for review right now?",
              with: "SELECT * FROM fsrs_cards WHERE due <= datetime('now') ORDER BY due ASC"
      answers "How are cards distributed across FSRS states?",
              with: "SELECT fsrs_state, COUNT(*) FROM fsrs_cards GROUP BY fsrs_state"
      answers "What is the average stability across the arsenal?",
              with: "SELECT AVG(stability) FROM fsrs_cards WHERE entity_type = 'move'"

      when_state :never_reviewed,
                 shows: :new_card_indicator,
                 message: "Card has reps=0 and last_review IS NULL — never been through a session"
      when_state :lapsed,
                 shows: :relearning_indicator,
                 message: "Card in relearning state (fsrs_state=3) — breakdancer forgot this move"
    end

    # ── 5. ReviewsTable ────────────────────────────────────────────────────────

    class ReviewsTable < Table
      purpose "Immutable log of every flashcard review rating event"

      semantics "Each row is a single review action — the breakdancer saw a card and rated " \
                "it. Reviews are append-only and never edited. They feed analytics, progress " \
                "tracking, and FSRS state transitions. The entity snapshot fields (v9+) " \
                "preserve context even if the original entity is later deleted."

      primary_key :id

      columns do
        id                    :text, not_null: true
        rating                :text, not_null: true,
                                     enum: %i[AGAIN HARD GOOD EASY]
        review_type           :text, not_null: true,
                                     enum: %i[MOVE COMBO MANUAL]
        reviewed_at           :datetime, not_null: true, default: :now
        move_id               :text, nullable: true
        combo_id              :text, nullable: true, since: :v8
        entity_id_snapshot    :text, nullable: true, since: :v9
        entity_type           :text, nullable: true, since: :v9
        entity_display_name   :text, nullable: true, since: :v9
        entity_category       :text, nullable: true, since: :v9
        fsrs_pre_state        :int, nullable: true
        fsrs_post_state       :int, nullable: true
      end

      foreign_key :move_id,  references: :moves
      foreign_key :combo_id, references: :combos

      depends_on :reviews_dao
      reads_from :moves_table, :combos_table, :fsrs_cards_table
      breaks_if  :review_type_enum_changes, :rating_enum_changes

      answers "How many reviews has the breakdancer done today?",
              with: "SELECT COUNT(*) FROM reviews WHERE reviewed_at >= date('now')"
      answers "What is the rating distribution for a move?",
              with: "SELECT rating, COUNT(*) FROM reviews WHERE move_id = ? GROUP BY rating"
      answers "When was the last review session?",
              with: "SELECT MAX(reviewed_at) FROM reviews"

      when_state :move_deleted,
                 shows: :orphaned_review_with_snapshot,
                 message: "move_id set to NULL via on_delete:set_null, but entity_id_snapshot preserves the original reference"
      when_state :combo_deleted,
                 shows: :orphaned_review_with_snapshot,
                 message: "combo_id set to NULL via on_delete:set_null, but entity snapshot fields preserve context"
      when_state :no_fsrs_state,
                 shows: :manual_review,
                 message: "fsrs_pre_state and fsrs_post_state are NULL — review was manual, not algorithm-driven"
    end

    # ── 6. AuraLinksTable ──────────────────────────────────────────────────────

    class AuraLinksTable < Table
      purpose "Directed edges in the move transition graph with affinity weights"

      semantics "An aura link is a transition from one move to another with an affinity " \
                "rating. Natural transitions flow easily, possible transitions require " \
                "effort, stretch transitions are aspirational. Together they form the " \
                "breakdancer's personal flow graph."

      primary_key :from_move_id, :to_move_id

      columns do
        from_move_id :text, not_null: true
        to_move_id   :text, not_null: true
        affinity     :text, not_null: true,
                            enum: %i[natural possible stretch]
        notes        :text, nullable: true
        created_at   :datetime, not_null: true, default: :now
      end

      foreign_key :from_move_id, references: :moves
      foreign_key :to_move_id,   references: :moves

      depends_on :aura_dao
      reads_from :moves_table
      breaks_if  :move_id_format_changes, :cascade_delete_creates_dangling_edges

      answers "What transitions are available from a given move?",
              with: "SELECT * FROM aura_links WHERE from_move_id = ? ORDER BY affinity"
      answers "How many natural vs stretch transitions exist?",
              with: "SELECT affinity, COUNT(*) FROM aura_links GROUP BY affinity"
      answers "Which moves have no outgoing transitions?",
              with: "SELECT m.* FROM moves m LEFT JOIN aura_links a ON m.id = a.from_move_id WHERE a.from_move_id IS NULL"
    end

    # ── 7. AuraPresetsTable ────────────────────────────────────────────────────

    class AuraPresetsTable < Table
      purpose "Named presets for aura link graph configurations"

      semantics "Presets save a named snapshot of graph visualization settings. The default " \
                "preset loads automatically. Breakdancers can create multiple presets to " \
                "explore different flow perspectives."

      primary_key :id

      columns do
        id         :text, not_null: true
        name       :text, not_null: true, min_length: 1
        is_default :int, not_null: true, default: 0
        created_at :datetime, not_null: true, default: :now
      end

      depends_on :aura_dao
      reads_from :aura_links_table
      breaks_if  :multiple_defaults_allowed

      answers "What is the default aura preset?",
              with: "SELECT * FROM aura_presets WHERE is_default = 1 LIMIT 1"
      answers "How many flow presets exist?",
              with: "SELECT COUNT(*) FROM aura_presets"
    end

    # ── 8. LabsTable ───────────────────────────────────────────────────────────

    class LabsTable < Table
      purpose "Practice projects and curated sets for focused breakdancing sessions"

      semantics "A lab is a time-boxed practice container. Projects are multi-session efforts " \
                "(e.g., 'learn windmill progression'). Sets are quick curated groups for a " \
                "single session. Status tracks the breakdancer's journey from idea to clean " \
                "execution."

      primary_key :id

      columns do
        id         :text, not_null: true
        name       :text, not_null: true, min_length: 1
        lab_type   :text, not_null: true, default: "project",
                          enum: %i[project set]
        status     :text, not_null: true, default: "idea",
                          enum: %i[idea attempting landed clean]
        notes      :text, nullable: true
        created_at :datetime, not_null: true, default: :now
        updated_at :datetime, not_null: true, default: :now
      end

      status :wip

      depends_on :labs_dao
      breaks_if  :lab_type_enum_changes, :status_enum_changes

      answers "What labs are currently active?",
              with: "SELECT * FROM labs WHERE status IN ('idea', 'attempting') ORDER BY updated_at DESC"
      answers "How many labs has the breakdancer completed?",
              with: "SELECT COUNT(*) FROM labs WHERE status = 'clean'"
      answers "What projects vs sets exist?",
              with: "SELECT lab_type, COUNT(*) FROM labs GROUP BY lab_type"

      when_state :idea,
                 shows: :spark_icon,
                 message: "Lab is just an idea — no practice sessions logged yet"
      when_state :clean,
                 shows: :completed_badge,
                 message: "Lab marked clean — the breakdancer has landed and polished the material"
    end

    # ── 9. LabMovesTable ───────────────────────────────────────────────────────

    class LabMovesTable < Table
      purpose "Join table linking labs to their curated move selections with ordering"

      semantics "Each row assigns a move to a lab with a sequence index. The ordering " \
                "determines practice priority within the lab. Deleting a move cascades " \
                "removal from all labs."

      primary_key :lab_id, :move_id

      columns do
        lab_id         :text, not_null: true
        move_id        :text, not_null: true
        sequence_index :int, not_null: true
        added_at       :datetime, not_null: true, default: :now
      end

      foreign_key :lab_id,  references: :labs
      foreign_key :move_id, references: :moves

      depends_on :labs_dao
      reads_from :labs_table, :moves_table
      breaks_if  :cascade_delete_disabled

      answers "What moves are in this lab?",
              with: "SELECT m.* FROM lab_moves lm JOIN moves m ON lm.move_id = m.id WHERE lm.lab_id = ? ORDER BY lm.sequence_index"
      answers "Which labs contain a given move?",
              with: "SELECT l.* FROM lab_moves lm JOIN labs l ON lm.lab_id = l.id WHERE lm.move_id = ?"
    end

    # ── 10. LabEntriesTable ────────────────────────────────────────────────────

    class LabEntriesTable < Table
      purpose "Session log entries within a lab — text notes and video clips"

      semantics "Each entry is a practice observation or recording within a lab. Entries " \
                "form a chronological journal of the breakdancer's progress on a lab " \
                "project. A lab with no entries is just a plan; entries turn it into practice."

      primary_key :id

      columns do
        id         :text, not_null: true
        lab_id     :text, nullable: true
        content    :text, not_null: true, min_length: 1
        video_path :text, nullable: true
        created_at :datetime, not_null: true, default: :now
      end

      foreign_key :lab_id, references: :labs

      depends_on :labs_dao
      reads_from :labs_table
      breaks_if  :lab_deleted_without_cascade

      answers "What entries exist for this lab?",
              with: "SELECT * FROM lab_entries WHERE lab_id = ? ORDER BY created_at DESC"
      answers "How many lab entries have video recordings?",
              with: "SELECT COUNT(*) FROM lab_entries WHERE video_path IS NOT NULL"

      when_state :no_video,
                 shows: :text_only_entry,
                 message: "Entry is text-only — no video clip attached to this observation"
      when_state :no_lab,
                 shows: :orphaned_entry,
                 message: "lab_id is NULL — entry exists independently after lab deletion (on_delete:cascade should prevent this)"
    end

    # ── 11. MilestonesTable ────────────────────────────────────────────────────

    class MilestonesTable < Table
      purpose "Goal markers within a lab — checkpoints the breakdancer aims to hit"

      semantics "Milestones are specific achievements within a lab project. They provide " \
                "structure and motivation — the breakdancer sets a goal ('land windmill " \
                "3x in a row') and checks it off when accomplished. Completing all " \
                "milestones signals the lab is ready for 'clean' status."

      primary_key :id

      columns do
        id           :text, not_null: true
        lab_id       :text, not_null: true
        title        :text, not_null: true, min_length: 1
        notes        :text, nullable: true
        completed_at :datetime, nullable: true
        created_at   :datetime, not_null: true, default: :now
      end

      foreign_key :lab_id, references: :labs

      depends_on :labs_dao
      reads_from :labs_table
      breaks_if  :lab_deleted_without_cascade

      answers "What milestones exist for this lab?",
              with: "SELECT * FROM milestones WHERE lab_id = ? ORDER BY created_at"
      answers "How many milestones are completed vs pending?",
              with: "SELECT CASE WHEN completed_at IS NOT NULL THEN 'done' ELSE 'pending' END AS status, COUNT(*) FROM milestones GROUP BY status"

      when_state :not_completed,
                 shows: :open_checkbox,
                 message: "completed_at is NULL — milestone is still pending"
      when_state :completed,
                 shows: :checked_badge_with_date,
                 message: "completed_at is set — milestone achieved, timestamp records when"
    end

    # ── 12. AchievementsTable ──────────────────────────────────────────────────

    class AchievementsTable < Table
      purpose "Gamification badges earned per move through progressive mastery tiers"

      semantics "Achievements track the breakdancer's progression through four tiers per " \
                "move: seed (first review), sprouting (consistent recall), growing (deep " \
                "retention), mastered (fully internalized). They provide visible progress " \
                "markers that motivate continued practice."

      primary_key :id

      columns do
        id          :text, not_null: true
        move_id     :text, not_null: true
        tier        :text, not_null: true, min_length: 1,
                           enum: %i[seed sprouting growing mastered]
        unlocked_at :datetime, not_null: true
        created_at  :datetime, not_null: true, default: :now
      end

      foreign_key :move_id, references: :moves

      depends_on :achievements_dao
      reads_from :moves_table, :fsrs_cards_table, :reviews_table
      breaks_if  :tier_enum_changes, :move_deleted_without_cascade

      answers "What achievements has the breakdancer unlocked?",
              with: "SELECT a.*, m.name FROM achievements a JOIN moves m ON a.move_id = m.id ORDER BY a.unlocked_at DESC"
      answers "How many moves have reached mastered tier?",
              with: "SELECT COUNT(DISTINCT move_id) FROM achievements WHERE tier = 'mastered'"
      answers "What tier has a specific move reached?",
              with: "SELECT tier FROM achievements WHERE move_id = ? ORDER BY unlocked_at DESC LIMIT 1"
    end

    # ── 13. BattleResultsTable ─────────────────────────────────────────────────

    class BattleResultsTable < Table
      purpose "Scored results from competitive practice battle sessions"

      semantics "Each row is the outcome of one battle session — a timed, gamified review " \
                "round where the breakdancer earns points for correct recalls. Battles " \
                "add competitive pressure to practice and track performance over time. " \
                "Difficulty affects scoring multipliers."

      primary_key :id

      columns do
        id              :text, not_null: true
        score           :int, not_null: true
        moves_reviewed  :int, not_null: true
        good_count      :int, not_null: true
        hard_count      :int, not_null: true
        again_count     :int, not_null: true
        longest_streak  :int, not_null: true
        difficulty      :text, not_null: true,
                               enum: %i[EASY MEDIUM HARD]
        played_at       :datetime, not_null: true, default: :now
      end

      status :wip

      depends_on :battle_dao
      reads_from :moves_table
      breaks_if  :difficulty_enum_changes

      answers "What is the breakdancer's highest battle score?",
              with: "SELECT MAX(score) FROM battle_results"
      answers "What is the average accuracy across battles?",
              with: "SELECT AVG(CAST(good_count AS REAL) / moves_reviewed) FROM battle_results WHERE moves_reviewed > 0"
      answers "How has battle performance trended over time?",
              with: "SELECT played_at, score, difficulty FROM battle_results ORDER BY played_at"
    end

    # ── 14. DecksTable ─────────────────────────────────────────────────────────

    class DecksTable < Table
      purpose "Custom review decks — smart (filter-based) or manual (hand-picked moves)"

      semantics "Decks let the breakdancer customize what gets reviewed. Smart decks use " \
                "JSON filter criteria (category, state, etc.) to dynamically select moves. " \
                "Manual decks use the deck_moves join table. session_size caps how many " \
                "cards appear per review session."

      primary_key :id

      columns do
        id              :text, not_null: true
        name            :text, not_null: true
        deck_type       :text, not_null: true, default: "smart",
                               enum: %i[smart manual]
        filter_criteria :text, nullable: true,
                               semantics: "JSON filter object — parsed at query time to build WHERE clauses"
        session_size    :int, nullable: true
        created_at      :datetime, not_null: true, default: :now
        updated_at      :datetime, not_null: true, default: :now
      end

      depends_on :decks_dao
      reads_from :moves_table, :fsrs_cards_table, :deck_moves_table
      breaks_if  :filter_criteria_schema_changes, :deck_type_enum_changes

      answers "What custom decks has the breakdancer created?",
              with: "SELECT * FROM decks ORDER BY updated_at DESC"
      answers "How many smart vs manual decks exist?",
              with: "SELECT deck_type, COUNT(*) FROM decks GROUP BY deck_type"

      when_state :no_filter_criteria,
                 shows: :all_moves_included,
                 message: "Smart deck with NULL filter_criteria includes all eligible moves"
      when_state :no_session_size,
                 shows: :unlimited_session,
                 message: "No cap on cards per session — all matching moves appear in review"
    end

    # ── 15. DeckMovesTable ─────────────────────────────────────────────────────

    class DeckMovesTable < Table
      purpose "Join table linking manual decks to their hand-picked moves"

      semantics "Only used by manual deck_type decks. Each row assigns a move to a deck. " \
                "Smart decks ignore this table entirely — they compute membership via " \
                "filter_criteria at query time."

      primary_key :deck_id, :move_id

      columns do
        deck_id :text, not_null: true
        move_id :text, not_null: true
      end

      foreign_key :deck_id, references: :decks
      foreign_key :move_id, references: :moves

      depends_on :decks_dao
      reads_from :decks_table, :moves_table
      breaks_if  :cascade_delete_disabled

      answers "What moves are in this manual deck?",
              with: "SELECT m.* FROM deck_moves dm JOIN moves m ON dm.move_id = m.id WHERE dm.deck_id = ?"
      answers "Which decks include a specific move?",
              with: "SELECT d.* FROM deck_moves dm JOIN decks d ON dm.deck_id = d.id WHERE dm.move_id = ?"
    end

    # ── 16. SyncLogTable ───────────────────────────────────────────────────────

    class SyncLogTable < Table
      purpose "Change-tracking log for two-phase cloud sync — records every mutation"

      semantics "Every create, update, or delete on a SyncAware table writes a row here. " \
                "The sync engine reads unsynced rows, pushes metadata, then marks synced. " \
                "Video sync is tracked separately via video_synced. This is the outbox " \
                "pattern — reliable delivery even if the app crashes mid-sync."

      primary_key :entity_id, :entity_table, :action

      columns do
        entity_id    :text, not_null: true
        entity_table :text, not_null: true
        action       :text, not_null: true,
                            enum: %i[create update delete]
        changed_at   :datetime, not_null: true, default: :now
        synced       :boolean, not_null: true, default: false
        video_synced :boolean, not_null: true, default: true
      end

      depends_on :sync_dao
      reads_from :moves_table, :combos_table, :reviews_table
      breaks_if  :sync_dao_stops_writing, :action_enum_changes

      answers "What changes are pending sync?",
              with: "SELECT * FROM sync_log WHERE synced = 0 ORDER BY changed_at"
      answers "Are there videos waiting to upload?",
              with: "SELECT * FROM sync_log WHERE video_synced = 0"
      answers "What was the last synced change?",
              with: "SELECT * FROM sync_log WHERE synced = 1 ORDER BY changed_at DESC LIMIT 1"

      when_state :all_synced,
                 shows: :green_checkmark,
                 message: "No pending rows — all mutations have been pushed to cloud"
      when_state :video_pending,
                 shows: :upload_progress_indicator,
                 message: "Metadata synced but video binary still uploading — large file transfer in progress"
    end

    # ── 17. AssetManifestTable ─────────────────────────────────────────────────

    class AssetManifestTable < Table
      purpose "Content-addressed registry of every video asset — the single source of truth for binary files"

      semantics "Each row is a unique video asset identified by its SHA-256 content hash. " \
                "The manifest tracks physical location, dimensions, provenance, and " \
                "tombstone state. Multiple moves can reference the same asset via " \
                "content_hash. This is the foundation of deduplication and multi-provider " \
                "cloud sync."

      primary_key :content_hash

      columns do
        content_hash       :text, not_null: true,
                                  semantics: "SHA-256 hex digest of the video binary — immutable identity"
        file_size_bytes    :int, not_null: true
        mime_type          :text, not_null: true, default: "video/mp4"
        duration_ms        :int, nullable: true
        width              :int, nullable: true
        height             :int, nullable: true
        local_path         :text, nullable: true
        local_verified_at  :datetime, nullable: true
        source_type        :text, not_null: true,
                                  enum: %i[camera photos files cloud_download legacy_migration]
        source_name        :text, nullable: true
        imported_at        :datetime, not_null: true
        deleted_at         :datetime, nullable: true
        tombstone_reason   :text, nullable: true,
                                  enum: %i[user replaced corrupted]
        copy_count         :int, not_null: true, default: 1
        last_sync_at       :datetime, nullable: true
      end

      index :idx_asset_manifest_local_path, [:local_path]

      concern :ContentAddressed

      depends_on :asset_manifest_dao, :asset_hash_service
      reads_from :moves_table, :combos_table
      writes_to  :asset_copies_table
      breaks_if  :content_hash_algorithm_changes, :manifest_corruption,
                 :local_path_resolver_breaks

      answers "Is a specific video asset available locally?",
              with: "SELECT local_path, local_verified_at FROM asset_manifest WHERE content_hash = ? AND local_path IS NOT NULL"
      answers "How much storage do video assets consume?",
              with: "SELECT SUM(file_size_bytes) FROM asset_manifest WHERE deleted_at IS NULL"
      answers "What assets have been tombstoned and why?",
              with: "SELECT content_hash, tombstone_reason, deleted_at FROM asset_manifest WHERE deleted_at IS NOT NULL"

      when_state :no_local_path,
                 shows: :cloud_only_indicator,
                 message: "Asset exists in manifest but not on device — must download from cloud provider"
      when_state :tombstoned,
                 shows: :deleted_asset_marker,
                 message: "Asset soft-deleted with reason — retained for sync reconciliation, not served to UI"
      when_state :no_dimensions,
                 shows: :unknown_aspect_ratio,
                 message: "Width/height NULL — video metadata extraction failed or was skipped"
    end

    # ── 18. AssetCopiesTable ───────────────────────────────────────────────────

    class AssetCopiesTable < Table
      purpose "Tracks every copy of a video asset across cloud providers with sync status"

      semantics "Each row is one copy of a content-addressed asset on a specific provider. " \
                "A single asset may have copies on local, iCloud, Google Drive, and S3 " \
                "simultaneously. The status field tracks the upload lifecycle from pending " \
                "through verified or failed."

      primary_key :id

      columns do
        id              :text, not_null: true
        content_hash    :text, not_null: true
        provider        :text, not_null: true,
                               enum: %i[local icloud gdrive s3]
        remote_path     :text, nullable: true
        remote_etag     :text, nullable: true
        verified_at     :datetime, nullable: true
        status          :text, not_null: true, default: "pending",
                               enum: %i[pending uploading verified failed deleted]
        upload_progress :real, nullable: true
        error_message   :text, nullable: true
        created_at      :datetime, not_null: true, default: :now
        updated_at      :datetime, not_null: true, default: :now
      end

      index :idx_asset_copies_hash, [:content_hash]

      foreign_key :content_hash, references: :asset_manifest

      depends_on :asset_copies_dao
      reads_from :asset_manifest_table, :sync_providers_table
      breaks_if  :provider_enum_changes, :status_enum_changes,
                 :content_hash_fk_integrity

      answers "Where are copies of a specific asset stored?",
              with: "SELECT provider, status, remote_path FROM asset_copies WHERE content_hash = ?"
      answers "How many copies are currently uploading?",
              with: "SELECT COUNT(*) FROM asset_copies WHERE status = 'uploading'"
      answers "What copies have failed and why?",
              with: "SELECT * FROM asset_copies WHERE status = 'failed' ORDER BY updated_at DESC"

      when_state :no_remote_path,
                 shows: :upload_not_started,
                 message: "Copy is pending or uploading — remote_path assigned after successful upload"
      when_state :failed,
                 shows: :error_indicator_with_message,
                 message: "Upload failed — error_message contains the reason, eligible for retry"
      when_state :verified,
                 shows: :cloud_checkmark,
                 message: "Copy verified on provider — remote_etag confirms integrity"
    end

    # ── 19. SyncProvidersTable ─────────────────────────────────────────────────

    class SyncProvidersTable < Table
      purpose "Configured cloud storage providers with auth state and quota tracking"

      semantics "Each row is a cloud provider the breakdancer has connected — iCloud, " \
                "Google Drive, or S3. The config_json holds provider-specific settings. " \
                "Quota tracking helps the UI warn when storage is running low. Disabling " \
                "a provider pauses all sync operations without losing configuration."

      primary_key :id

      columns do
        id            :text, not_null: true
        provider_type :text, not_null: true,
                             enum: %i[icloud gdrive s3]
        display_name  :text, not_null: true
        enabled       :boolean, not_null: true, default: true
        config_json   :text, nullable: true
        quota_bytes   :int, nullable: true
        used_bytes    :int, nullable: true
        last_auth_at  :datetime, nullable: true
        created_at    :datetime, not_null: true, default: :now
      end

      depends_on :sync_providers_dao
      reads_from :asset_copies_table
      breaks_if  :provider_type_enum_changes, :config_json_schema_changes

      answers "What cloud providers are enabled?",
              with: "SELECT * FROM sync_providers WHERE enabled = 1"
      answers "How much cloud storage is remaining?",
              with: "SELECT display_name, quota_bytes - used_bytes AS remaining FROM sync_providers WHERE quota_bytes IS NOT NULL"
      answers "When was the last successful auth for each provider?",
              with: "SELECT display_name, last_auth_at FROM sync_providers ORDER BY last_auth_at DESC"

      when_state :disabled,
                 shows: :paused_provider_badge,
                 message: "Provider disabled — all sync operations paused, configuration retained"
      when_state :no_auth,
                 shows: :auth_required_warning,
                 message: "last_auth_at is NULL — provider configured but never authenticated"
      when_state :quota_unknown,
                 shows: :no_quota_display,
                 message: "quota_bytes NULL — provider does not report quota (e.g., local-only fallback)"
    end

    # ── 20. SyncOperationsTable ────────────────────────────────────────────────

    class SyncOperationsTable < Table
      purpose "Queue of pending and in-progress sync operations across all providers"

      semantics "Each row is a single sync task — upload, download, verify, or delete. " \
                "Operations are queued, prioritized, and retried on failure. The sync " \
                "engine processes this table as a work queue, advancing status from queued " \
                "through in_progress to completed or failed. Priority and retry logic " \
                "ensure important assets sync first and transient errors are tolerated."

      primary_key :id

      columns do
        id               :text, not_null: true
        content_hash     :text, not_null: true
        provider_id      :text, not_null: true
        operation_type   :text, not_null: true,
                                enum: %i[upload download verify delete_remote]
        status           :text, not_null: true, default: "queued",
                                enum: %i[queued in_progress completed failed]
        priority         :int, not_null: true, default: 0
        retry_count      :int, not_null: true, default: 0
        max_retries      :int, not_null: true, default: 3
        error_message    :text, nullable: true
        bytes_transferred :int, not_null: true, default: 0
        total_bytes      :int, not_null: true, default: 0
        created_at       :datetime, not_null: true, default: :now
        started_at       :datetime, nullable: true
        completed_at     :datetime, nullable: true
      end

      index :idx_sync_operations_status, %i[status priority]

      depends_on :sync_operations_dao
      reads_from :asset_manifest_table, :sync_providers_table, :asset_copies_table
      breaks_if  :operation_type_enum_changes, :status_enum_changes,
                 :provider_id_fk_integrity

      answers "What sync operations are currently running?",
              with: "SELECT * FROM sync_operations WHERE status = 'in_progress'"
      answers "What operations are queued, ordered by priority?",
              with: "SELECT * FROM sync_operations WHERE status = 'queued' ORDER BY priority DESC, created_at ASC"
      answers "What operations have exhausted retries?",
              with: "SELECT * FROM sync_operations WHERE status = 'failed' AND retry_count >= max_retries"

      when_state :queued,
                 shows: :pending_in_queue,
                 message: "Operation waiting to be picked up by sync engine — ordered by priority"
      when_state :in_progress,
                 shows: :progress_bar,
                 message: "Actively transferring — bytes_transferred/total_bytes shows progress percentage"
      when_state :failed_with_retries_remaining,
                 shows: :retry_pending_indicator,
                 message: "Operation failed but retry_count < max_retries — will be retried automatically"
      when_state :permanently_failed,
                 shows: :error_badge,
                 message: "retry_count >= max_retries — requires manual intervention or config fix"
    end
  end
end
