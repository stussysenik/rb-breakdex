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

      # ── Contract ──

      def contract
        {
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
      end
    end
  end
end
