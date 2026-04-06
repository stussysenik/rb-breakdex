# frozen_string_literal: true

# ╔══════════════════════════════════════════════════════════════════════════════╗
# ║  BREAKDEX — Design Tokens                                                  ║
# ║                                                                            ║
# ║  The visual DNA of the breakdex app, extracted from the Flutter design     ║
# ║  system into Token DSL nodes. Every color, font size, spacing value, and   ║
# ║  depth level lives here as a single source of truth.                       ║
# ║                                                                            ║
# ║  Source: lib/theme/ in breakdex-flutter                                    ║
# ║  Tokens: ColorSystem, Typography, Spacing, Depth                           ║
# ╚══════════════════════════════════════════════════════════════════════════════╝

require_relative "../breakdex"

module Breakdex
  module DesignTokens

    # ── COLOR SYSTEM ──────────────────────────────────────────────────────────
    #
    # Four-mode palette (light, dark, mono_light, mono_dark) plus semantic
    # state and action colors that never change between modes.
    # The accent color is user-configurable but defaults to the brand blue.

    class ColorSystem < Token
      purpose "Adaptive color palette with four theme modes and semantic state/action colors"

      semantics "Maps every surface, text, and interactive element to a named color " \
                "token so the UI never references raw hex values directly. Mode " \
                "switching is instant because every widget reads from the same token " \
                "map — only the underlying values rotate."

      # ── Theme modes ──

      mode :light,
           bg: "#F8FAFC", card: "#FFFFFF", fill: "#F1F5F9",
           text: "#0B0D12", secondary: "#5A6272", separator: "#D9E0EA"

      mode :dark,
           bg: "#090B10", card: "#11141B", fill: "#1A1F29",
           text: "#F7FAFF", secondary: "#A7B1C2", separator: "#283041"

      mode :mono_light,
           bg: "#F7F7F7", card: "#FFFFFF", fill: "#F0F0F0",
           text: "#111111", secondary: "#5F5F5F", separator: "#111111"

      mode :mono_dark,
           bg: "#090909", card: "#111111", fill: "#181818",
           text: "#F4F4F4", secondary: "#B3B3B3", separator: "#F4F4F4"

      # ── Accent ──

      value :accent, "#1F5EFF"

      # ── Semantic state colors (FSRS card states) ──

      value :state_new,      "#E45D7A"
      value :state_learning, "#2F6BFF"
      value :state_mastery,  "#1F8A70"

      # ── Action colors (review rating buttons) ──

      value :action_again, "#C23B2A"
      value :action_hard,  "#B7791F"
      value :action_good,  "#1F7A4F"
      value :action_easy,  "#0D9F9A"

      # ── Semantic layer ──

      answers "What color is the background?",
              with: :depends_on_active_mode

      answers "How do I add a new theme mode?",
              with: :add_a_mode_entry_with_bg_card_fill_text_secondary_separator

      answers "Why four modes instead of two?",
              with: :mono_modes_reduce_visual_noise_for_accessibility_and_focus

      configured_by :theme_setting_provider, :accent_color_provider,
                    :learning_state_colors_provider

      breaks_if :token_key_renamed_without_migration,
                :mode_missing_required_surface_key,
                :accent_value_fails_contrast_check
    end

    # ── TYPOGRAPHY ────────────────────────────────────────────────────────────
    #
    # Font families and an IBM Carbon Productive type scale.
    # The active font family is user-selectable; the scale stays constant.

    class Typography < Token
      purpose "IBM Carbon Productive type scale with selectable font families"

      semantics "Defines a fixed set of size/weight/line-height triples that every " \
                "text widget references by semantic name (title_large, body_small, " \
                "etc.). Font family is orthogonal — switching from Inter to Outfit " \
                "re-renders all text without touching the scale."

      # ── Font families ──

      value :inter,          "Inter"
      value :outfit,         "Outfit"
      value :poppins,        "Poppins"
      value :space_mono,     "Space Mono"
      value :jetbrains_mono, "JetBrains Mono"
      value :system,         "platform native"

      # ── Type scale (IBM Carbon Productive) ──

      scale title_large:    { size: 30, weight: 700, line_height: 36 },
            title_medium:   { size: 24, weight: 600, line_height: 30 },
            title_small:    { size: 20, weight: 600, line_height: 26 },
            body_medium:    { size: 16, weight: 400, line_height: 24 },
            body_small:     { size: 14, weight: 400, line_height: 20 },
            caption:        { size: 12, weight: 500, line_height: 16 },
            section_header: { size: 12, weight: 700, line_height: 16, letter_spacing: 1.2 }

      # ── Semantic layer ──

      answers "What font is active?",
              with: :read_font_family_provider_defaults_to_inter

      answers "How do I add a new type scale step?",
              with: :add_entry_to_scale_hash_and_reference_in_text_theme

      answers "Why Carbon Productive over Material type scale?",
              with: :tighter_vertical_rhythm_for_dense_card_layouts

      configured_by :font_family_provider, :text_scale_factor_provider

      breaks_if :font_asset_missing_from_pubspec,
                :scale_key_renamed_without_updating_widgets,
                :line_height_removed_causing_text_overlap
    end

    # ── SPACING ───────────────────────────────────────────────────────────────
    #
    # A linear spacing ramp plus a separate border-radius ramp.
    # Every margin, padding, and gap references these tokens.

    class Spacing < Token
      purpose "Consistent spacing ramp and border-radius scale for layout harmony"

      semantics "A small set of named spacing values that every widget uses for " \
                "padding, margins, and gaps. The radius scale is separate because " \
                "border radii follow a different visual progression than spacing. " \
                "screen_edge is the universal horizontal inset for full-width screens."

      # ── Spacing scale ──

      scale xs: 4, sm: 8, md: 16, lg: 24, xl: 32, xxl: 48, screen_edge: 20

      # ── Border-radius scale ──

      value :radius_xs, 6
      value :radius_sm, 10
      value :radius_md, 16
      value :radius_lg, 22
      value :radius_xl, 30

      # ── Semantic layer ──

      answers "What padding should a card use?",
              with: :md_16_for_internal_padding_sm_8_for_tight_elements

      answers "What is screen_edge for?",
              with: :horizontal_inset_on_full_width_scrollable_screens

      answers "How do I pick between sm and md?",
              with: :sm_for_related_elements_md_for_section_boundaries

      configured_by :media_query_provider, :accessibility_text_scale_provider

      breaks_if :spacing_value_changed_without_visual_audit,
                :screen_edge_removed_causing_edge_to_edge_bleed,
                :radius_scale_inverted
    end

    # ── DEPTH ─────────────────────────────────────────────────────────────────
    #
    # Z-index ordering, five depth levels with shadow/scale/blur parameters,
    # and named shadow presets for one-liner elevation.

    class Depth < Token
      purpose "Layered depth system with z-index, parametric depth levels, and shadow presets"

      semantics "Every elevated surface picks a depth level (sunken through overlay) " \
                "which bundles scale, blur, shadow, and parallax into a single semantic " \
                "choice. Shadow presets offer shorthand for common elevation patterns. " \
                "Z-index values prevent layer fights by giving each tier a fixed lane."

      # ── Z-index scale ──

      scale background: -1, content: 0, raised: 1, overlay: 2, top: 3

      # ── Depth levels ──

      value :sunken, {
        scale: 0.98, blur: 0,
        shadow_opacity: 0.0, parallax: 0.0
      }

      value :flat, {
        scale: 1.0, blur: 0,
        shadow_opacity: 0.06, shadow_offset_y: 2, shadow_blur: 8,
        parallax: 0.0
      }

      value :elevated, {
        scale: 1.0, blur: 0,
        shadow_opacity: 0.12, shadow_offset_y: 4, shadow_blur: 16,
        parallax: 0.5
      }

      value :floating, {
        scale: 1.005, blur: 0,
        shadow_opacity: 0.18, shadow_offset_y: 8, shadow_blur: 28,
        parallax: 1.0
      }

      value :overlay_level, {
        scale: 1.01, blur: 20,
        shadow_opacity: 0.24, shadow_offset_y: 16, shadow_blur: 40,
        parallax: 1.5
      }

      # ── Shadow presets ──

      value :shadow_soft, {
        blur: 12, offset_y: 4,
        light_color: "#140F0B08", dark_color: "#42000000"
      }

      value :shadow_raised, {
        blur: 22, offset_y: 10,
        light_color: "#1A0F0B08", dark_color: "#52000000"
      }

      value :shadow_focus, {
        blur: 34, offset_y: 16,
        light_color: "#260F0B08", dark_color: "#66000000"
      }

      value :shadow_layered, {
        ambient: { blur: 20, light_color: "#140F0B08", dark_color: "#42000000" },
        key:     { blur: 16, light_color: "#1A0F0B08", dark_color: "#52000000" }
      }

      # ── Semantic layer ──

      answers "Which depth level for a bottom sheet?",
              with: :overlay_level_with_blur_20_and_parallax_1_5

      answers "How do shadow presets differ from depth levels?",
              with: :presets_are_shorthand_for_box_shadow_only_levels_include_scale_and_parallax

      answers "What prevents z-index conflicts?",
              with: :fixed_z_index_scale_with_five_named_tiers

      configured_by :depth_provider, :reduced_motion_provider

      when_state :reduced_motion_enabled,
                 parallax: 0.0, blur: 0, shadow_opacity: :unchanged

      breaks_if :z_index_values_overlap,
                :depth_level_missing_required_key,
                :shadow_color_format_invalid
    end
  end
end
