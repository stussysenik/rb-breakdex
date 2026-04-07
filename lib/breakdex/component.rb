# frozen_string_literal: true

module Breakdex
  # Base class for all architecture components.
  # Provides the declarative DSL methods that model relationships between parts of the system.
  class Component
    # ── Scalar declarations ──

    class << self
      def purpose(text = nil)
        if text
          @purpose = text
          ensure_registered!
        end
        @purpose
      end
      alias_method :_purpose, :purpose

      def platform(value = nil)
        value ? @platform = value : @platform
      end
      alias_method :_platform, :platform

      def language(value = nil)
        value ? @language = value : @language
      end
      alias_method :_language, :language

      def file(path = nil)
        path ? @file = path : @file
      end
      alias_method :_file, :file

      # ── Collection declarations ──

      def depends_on(*syms)    = syms.empty? ? (_depends_on)    : (ensure_registered!; _depends_on.concat(syms))
      def writes_to(*syms)     = syms.empty? ? (_writes_to)     : (ensure_registered!; _writes_to.concat(syms))
      def reads_from(*syms)    = syms.empty? ? (_reads_from)    : (ensure_registered!; _reads_from.concat(syms))
      def renders_with(*syms)  = syms.empty? ? (_renders_with)  : (ensure_registered!; _renders_with.concat(syms))
      def edited_by(*syms)     = syms.empty? ? (_edited_by)     : (ensure_registered!; _edited_by.concat(syms))
      def configured_by(*syms) = syms.empty? ? (_configured_by) : (ensure_registered!; _configured_by.concat(syms))
      def touches(*syms)       = syms.empty? ? (_touches)       : (ensure_registered!; _touches.concat(syms))
      def breaks_if(*syms)     = syms.empty? ? (_breaks_if)     : (ensure_registered!; _breaks_if.concat(syms))
      def validated_by(*syms)  = syms.empty? ? (_validated_by)  : (ensure_registered!; _validated_by.concat(syms))
      def routes(*paths)       = paths.empty? ? (_routes)       : (ensure_registered!; _routes.concat(paths))
      def status(*syms)        = syms.empty? ? (_status)        : (ensure_registered!; _status.concat(syms))

      def safe_change(note)    = _safe_changes << note
      def failure_mode(note)   = _failure_modes << note

      # ── Semantic layer ──
      # Natural-language-queryable metadata that makes every node a knowledge node.

      def semantics(text = nil)
        if text
          @semantics = text
          ensure_registered!
        end
        @semantics
      end

      def answers(question, with:)
        ensure_registered!
        _answers[question] = with
      end

      def when_state(condition, **behavior)
        ensure_registered!
        _states[condition] = behavior
      end

      def prefer(pattern, over:, because:)
        ensure_registered!
        _preferences << { use: pattern, over: over, reason: because }
      end

      def invariant(description, enforced_by: nil)
        ensure_registered!
        _invariants << { rule: description, enforced_by: enforced_by }
      end

      # ── Accessors for stored data ──

      def _depends_on    = (@depends_on    ||= [])
      def _writes_to     = (@writes_to     ||= [])
      def _reads_from    = (@reads_from    ||= [])
      def _renders_with  = (@renders_with  ||= [])
      def _edited_by     = (@edited_by     ||= [])
      def _configured_by = (@configured_by ||= [])
      def _touches       = (@touches       ||= [])
      def _breaks_if     = (@breaks_if     ||= [])
      def _validated_by  = (@validated_by  ||= [])
      def _routes        = (@routes        ||= [])
      def _status        = (@status        ||= [])
      def _safe_changes  = (@safe_changes  ||= [])
      def _failure_modes = (@failure_modes ||= [])

      # Semantic accessors
      def _answers      = (@answers      ||= {})
      def _states       = (@states       ||= {})
      def _preferences  = (@preferences  ||= [])
      def _invariants   = (@invariants   ||= [])

      # ── Registration ──

      def ensure_registered!
        return if @registered || self == Component

        if name && !name.empty?
          Registry.register(self) unless Registry.find(name)
          @registered = true
        end
      end

      # ── Identity ──

      def kind = :component

      def cluster
        mod = name&.split("::")&.slice(0...-1)&.last
        mod unless mod == "Breakdex"
      end

      # ── Source location ──

      # Returns the source file and line where this component class is defined,
      # with the path made relative to the gem root (rb-breakdex/).
      # @return [Hash, nil] {file: "relative/path.rb", line_start: N} or nil
      def source_location
        loc = if respond_to?(:name) && name
                begin
                  Object.const_source_location(name)
                rescue TypeError, NameError
                  nil
                end
              end
        loc ||= begin
                  method(:purpose).source_location if method_defined?(:purpose) || respond_to?(:purpose)
                rescue NameError
                  nil
                end
        return nil unless loc && loc[0]

        file_path = loc[0]
        # Make path relative to the gem root
        gem_root_marker = "rb-breakdex/"
        idx = file_path.index(gem_root_marker)
        relative = idx ? file_path[(idx + gem_root_marker.length)..] : file_path

        { file: relative, line_start: loc[1] }
      end

      # ── Contract ──

      def contract
        base = {
          name: name,
          kind: kind,
          cluster: cluster,
          owns: _writes_to,
          reads: _reads_from,
          writes: _writes_to,
          controlled_by: _configured_by,
          failure_modes: _failure_modes,
          safe_change_notes: _safe_changes
        }
        # Include semantic fields when present
        base[:semantics]   = @semantics    if @semantics
        base[:answers]     = _answers      unless _answers.empty?
        base[:states]      = _states       unless _states.empty?
        base[:preferences] = _preferences  unless _preferences.empty?
        base[:invariants]  = _invariants   unless _invariants.empty?
        base[:source_location] = source_location if source_location
        base
      end

      # Full contract with all semantic metadata for rich JSON export.
      # Includes type-specific fields (Table columns, Token values, Screen routes, etc.)
      def full_contract
        base = contract

        # All components: relationship edges
        base[:depends_on]    = _depends_on    unless _depends_on.empty?
        base[:writes_to]     = _writes_to     unless _writes_to.empty?
        base[:reads_from]    = _reads_from    unless _reads_from.empty?
        base[:renders_with]  = _renders_with  unless _renders_with.empty?
        base[:edited_by]     = _edited_by     unless _edited_by.empty?
        base[:configured_by] = _configured_by unless _configured_by.empty?
        base[:touches]       = _touches       unless _touches.empty?
        base[:breaks_if]     = _breaks_if     unless _breaks_if.empty?
        base[:validated_by]  = _validated_by  unless _validated_by.empty?
        base[:routes]        = _routes        unless _routes.empty?
        base[:status]        = _status        unless _status.empty?
        base[:purpose]       = _purpose       if _purpose
        base[:platform]      = _platform      if _platform
        base[:language]      = _language      if _language
        base[:file]          = _file          if _file

        # Table-specific fields
        base[:columns]      = _columns      if respond_to?(:_columns) && !_columns.empty?
        base[:concerns]     = _concerns     if respond_to?(:_concerns) && !_concerns.empty?
        base[:foreign_keys] = _foreign_keys if respond_to?(:_foreign_keys) && !_foreign_keys.empty?
        base[:indexes]      = _indexes      if respond_to?(:_indexes) && !_indexes.empty?
        base[:primary_key]  = _primary_key  if respond_to?(:_primary_key) && !_primary_key.empty?
        base[:triggers]     = _triggers     if respond_to?(:_triggers) && !_triggers.empty?

        # Token-specific fields
        base[:values]       = _values       if respond_to?(:_values) && !_values.empty?
        base[:modes]        = _modes        if respond_to?(:_modes) && !_modes.empty?
        base[:scale]        = _scale        if respond_to?(:_scale) && !_scale.empty?

        # Screen-specific fields
        base[:tab]          = tab           if respond_to?(:tab) && tab
        base[:view_modes]   = _view_modes   if respond_to?(:_view_modes) && !_view_modes.empty?
        base[:interactions] = _interactions if respond_to?(:_interactions) && !_interactions.empty?
        base[:empty_state]  = empty_state   if respond_to?(:empty_state) && empty_state
        base[:modal]        = modal?        if respond_to?(:modal?)
        base[:loading_state] = loading_state if respond_to?(:loading_state) && loading_state
        base[:error_state]   = error_state   if respond_to?(:error_state) && error_state

        # Animation-specific fields
        base[:durations]    = _durations    if respond_to?(:_durations) && !_durations.empty?
        base[:curves]       = _curves       if respond_to?(:_curves) && !_curves.empty?
        base[:springs]      = _springs      if respond_to?(:_springs) && !_springs.empty?
        base[:respects]     = _respects     if respond_to?(:_respects) && !_respects.empty?

        base
      end
    end
  end
end
