# frozen_string_literal: true

# ╔══════════════════════════════════════════════════════════════════════════════╗
# ║  BREAKDEX — Motion System                                                  ║
# ║                                                                            ║
# ║  Animation vocabulary for the breakdex-flutter app. Every node declares    ║
# ║  exact timing, curves, and physics values drawn from IBM Carbon-inspired   ║
# ║  motion tokens. Each Animation is a first-class architecture component     ║
# ║  with purpose, semantics, accessibility kill switches, and render targets. ║
# ║                                                                            ║
# ║  Source of truth: lib/core/theme/motion_timing.dart,                       ║
# ║                   lib/core/theme/motion_curves.dart,                       ║
# ║                   lib/features/review/widgets/celebration_overlay.dart,    ║
# ║                   lib/shared/widgets/pressable_feedback.dart,              ║
# ║                   lib/features/review/widgets/streak_burst.dart,           ║
# ║                   lib/features/navigation/widgets/navigation_motion.dart   ║
# ╚══════════════════════════════════════════════════════════════════════════════╝

require_relative "../breakdex"

module Breakdex
  module Motion
    # ── Foundation: Named Durations ─────────────────────────────────────────
    #
    # IBM Carbon-inspired timing scale. Every animation in the system picks
    # from this palette rather than hard-coding milliseconds.

    class MotionTiming < Animation
      purpose "Named duration palette — IBM Carbon-inspired timing scale for consistent animation pacing"

      semantics "Provides five named durations from 70ms (micro-interactions) to 400ms " \
                "(deliberate transitions). Every animation in the app references these " \
                "tokens rather than hard-coding milliseconds, ensuring a unified rhythm."

      # ── Durations (ms) ──
      duration :fast01,      70   # Micro-feedback: icon swap, checkbox tick
      duration :fast02,     110   # Small state change: chip toggle, ripple
      duration :moderate01, 150   # Standard transition: panel expand, tab switch
      duration :moderate02, 240   # Emphasized transition: modal entry, card flip
      duration :slow01,     400   # Deliberate motion: page-level crossfade, onboarding

      renders_with :every_screen

      configured_by :theme_setting_provider

      respects :prefers_reduced_motion
      respects :disable_animations

      answers "How fast should a micro-interaction feel?",
              with: :fast01
      answers "What is the default transition duration?",
              with: :moderate01
      answers "When should I use slow01?",
              with: "Page-level transitions and onboarding sequences where the user needs time to track the change"

      when_state :reduced_motion, durations_become: 0
      when_state :power_save_mode, prefer: :fast01, for_everything: true
    end

    # ── Foundation: Named Curves & Springs ──────────────────────────────────
    #
    # Three named easing curves plus two physics springs. Curves encode
    # semantic intent (productive vs. expressive vs. entrance) so designers
    # and engineers share a vocabulary.

    class MotionCurves < Animation
      purpose "Named easing curves and physics springs — semantic motion vocabulary"

      semantics "Three easing curves encode intent: productive for functional transitions, " \
                "expressive for feedback and delight, entrance for elements appearing. " \
                "Two springs handle physics-based motion: gentle for layout shifts, " \
                "bouncy for playful entrances."

      # ── Easing Curves ──
      curve :productive, "easeInOutCubic"  # Page changes, expanding panels
      curve :expressive, "easeOutBack"     # Feedback & delight: rating confirmation
      curve :entrance,   "easeOut"         # Fade-ins, slide-ups, first appearance

      # ── Physics Springs ──
      spring :gentle, mass: 1, stiffness: 200, damping: 15  # Layout transitions, reorder
      spring :bouncy, mass: 1, stiffness: 150, damping: 10  # FAB entrance, card flip

      renders_with :every_screen

      configured_by :theme_setting_provider

      respects :prefers_reduced_motion
      respects :disable_animations

      answers "Which curve for a page transition?",
              with: "productive (easeInOutCubic) — symmetric acceleration feels purposeful"
      answers "Which curve for a success animation?",
              with: "expressive (easeOutBack) — slight overshoot conveys energy and delight"
      answers "Which spring for a card flip?",
              with: "bouncy (mass:1, stiffness:150, damping:10) — low damping lets it ring"

      when_state :reduced_motion, curves_become: "linear", springs_disabled: true
    end

    # ── Composite: Celebration Overlay ──────────────────────────────────────
    #
    # Full-screen particle burst that fires after a review milestone.
    # 28 mixed-shape particles colored with learning-state tokens.

    class CelebrationOverlay < Animation
      purpose "Full-screen confetti particle burst for review milestones"

      semantics "Fires after review milestones (streak, mastery unlock). " \
                "28 particles — mixed circles and rectangles — burst from center " \
                "with physics-based arcs. Title scales in with elasticOut, " \
                "entire overlay fades out in the final 30% of the timeline. " \
                "Auto-dismisses after 1500ms; tap-to-dismiss also supported."

      # ── Timing ──
      duration :total,       1_500  # Full overlay lifecycle
      duration :title_in,      450  # Interval(0, 0.3) of 1500ms
      duration :fade_out_start, 1_050  # Interval(0.7, 1.0) begins at 70% of 1500ms

      # ── Curves ──
      curve :title_scale,  "elasticOut"   # CurvedAnimation Interval(0, 0.3)
      curve :fade_out,     "easeOut"      # CurvedAnimation Interval(0.7, 1.0)

      # ── Physics ──
      spring :particle_physics, mass: 1, stiffness: 120, damping: 8  # Custom spring for particle arcs

      # ── Particle Config ──
      # 28 particles, mixed circles & rectangles
      # Colors: stateNew, stateLearning, stateMastery, actionGood, primary
      #
      # Encoded as metadata so agents can reason about the visual:
      when_state :particle_config,
                 count: 28,
                 shapes: %i[circle rectangle],
                 colors: %i[state_new state_learning state_mastery action_good primary]

      when_state :auto_dismiss, after_ms: 1_500
      when_state :tap_dismiss, enabled: true

      renders_with :flashcard_review_screen
      configured_by :review_card_display_settings_provider

      respects :prefers_reduced_motion
      respects :disable_animations

      answers "How many particles does the celebration use?",
              with: "28 mixed circles and rectangles, colored with learning-state tokens"
      answers "How long does the celebration last?",
              with: "1500ms total — title scales in during 0-30%, fades out during 70-100%"
      answers "Can the user dismiss it early?",
              with: "Yes — tap anywhere to dismiss immediately"
    end

    # ── Composite: Pressable Feedback ───────────────────────────────────────
    #
    # Tactile press-down scale + haptic response applied to tappable elements.

    class PressableFeedback < Animation
      purpose "Tactile scale-down feedback with haptic response on tappable elements"

      semantics "Provides physical press feedback: element scales from 1.0 to 0.98 on " \
                "tap-down with easeInQuad (150ms), then springs back with easeOutBack " \
                "(240ms). Haptic lightImpact fires on tap-down. The scaleEnd is " \
                "configurable per-widget. Disabled when MediaQuery.disableAnimations is true."

      # ── Timing ──
      duration :forward,  150  # moderate01 — press-down
      duration :reverse,  240  # moderate02 — spring-back

      # ── Curves ──
      curve :forward, "easeInQuad"   # Quick engagement on press
      curve :reverse, "easeOutBack"  # Satisfying overshoot on release

      # ── Scale Values ──
      when_state :idle,     scale: 1.0
      when_state :pressed,  scale: 0.98  # configurable via scaleEnd parameter
      when_state :haptic,   feedback: "HapticFeedback.lightImpact()", trigger: :tap_down

      renders_with :move_list_screen, :combo_detail_screen, :flashcard_review_screen,
                   :flow_screen, :stats_screen

      configured_by :theme_setting_provider

      respects :prefers_reduced_motion
      respects :disable_animations

      answers "What is the press-down scale factor?",
              with: "0.98 (configurable via scaleEnd parameter)"
      answers "Does it trigger haptics?",
              with: "Yes — HapticFeedback.lightImpact() fires on tap-down"
      answers "How do forward and reverse differ?",
              with: "Forward is 150ms easeInQuad (snappy engagement), reverse is 240ms easeOutBack (satisfying bounce-back)"
    end

    # ── Composite: Streak Burst ─────────────────────────────────────────────
    #
    # Radial particle burst that fires when a streak milestone is hit.

    class StreakBurst < Animation
      purpose "Radial particle burst celebrating streak milestones"

      semantics "Fires when an integer streak value crosses a milestone threshold. " \
                "12 particles radiate outward with custom angle and speed generation, " \
                "fading as they travel. Triggered by integer change detection, not " \
                "explicit user action."

      # ── Timing ──
      duration :total, 600  # Full burst lifecycle

      # ── Particle Config ──
      when_state :particle_config,
                 count: 12,
                 angle_generation: :custom,
                 speed_generation: :custom

      when_state :trigger, on: :integer_change, source: :streak_milestone

      renders_with :flashcard_review_screen, :stats_screen

      configured_by :review_session_provider

      respects :prefers_reduced_motion
      respects :disable_animations

      answers "How many particles does the streak burst use?",
              with: "12 particles with custom angle and speed generation"
      answers "What triggers the burst?",
              with: "Integer change detection — fires when streak value crosses a milestone"
      answers "How long does the burst last?",
              with: "600ms total duration"
    end

    # ── Composite: Navigation Motion ────────────────────────────────────────
    #
    # Platform-aware navigation transitions: bottom bar blur, segmented
    # control switch, and page-level transitions that respect OS conventions.

    class NavigationMotion < Animation
      purpose "Platform-aware navigation transitions — bottom bar, segments, and page changes"

      semantics "Three layers of navigation motion: (1) bottom nav bar uses " \
                "BackdropFilter blur at sigma 20x20 over surface at 0.85 opacity, " \
                "(2) segmented control switches with 150ms productive curve, " \
                "(3) page transitions use fade on Android and Cupertino slide on iOS/macOS. " \
                "All transitions are platform-aware to feel native."

      # ── Timing ──
      duration :segment_switch, 150  # Segmented control transition

      # ── Curves ──
      curve :segment_switch, "easeInOutCubic"  # productive curve for segments

      # ── Bottom Nav Config ──
      when_state :bottom_nav,
                 backdrop_filter: { sigma_x: 20, sigma_y: 20 },
                 surface_opacity: 0.85

      # ── Page Transitions (platform-aware) ──
      when_state :page_transition_android, style: :fade
      when_state :page_transition_ios,     style: :cupertino_slide
      when_state :page_transition_macos,   style: :cupertino_slide

      renders_with :move_list_screen, :combo_detail_screen, :flashcard_review_screen,
                   :flow_screen, :stats_screen, :settings_screen, :lab_screen

      configured_by :go_router, :theme_setting_provider

      respects :prefers_reduced_motion
      respects :disable_animations

      answers "What blur values does the bottom nav use?",
              with: "BackdropFilter with sigmaX:20 and sigmaY:20 over surface at 0.85 opacity"
      answers "How fast is the segmented control transition?",
              with: "150ms with the productive curve (easeInOutCubic)"
      answers "Are page transitions platform-specific?",
              with: "Yes — fade on Android, Cupertino slide on iOS and macOS"
    end
  end
end
