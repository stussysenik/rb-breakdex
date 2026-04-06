# frozen_string_literal: true

module Breakdex
  # Typed component subclasses.
  # Each auto-registers in the Registry when subclassed via `class Foo < Feature`.
  # For Class.new usage (tests), registration defers until the first DSL call.

  class Feature < Component
    class << self
      def kind = :feature

      def inherited(subclass)
        super
        subclass.ensure_registered!
      end
    end
  end

  class Service < Component
    class << self
      def kind = :service

      def inherited(subclass)
        super
        subclass.ensure_registered!
      end
    end
  end

  class Plugin < Component
    class << self
      def kind = :plugin

      def inherited(subclass)
        super
        subclass.ensure_registered!
      end
    end
  end

  class Theme < Component
    class << self
      def kind = :theme

      def inherited(subclass)
        super
        subclass.ensure_registered!
      end
    end
  end

  class System < Component
    class << self
      def kind = :system

      def inherited(subclass)
        super
        subclass.ensure_registered!
      end
    end
  end

  # ── New semantic types ──────────────────────────────────────────────────────

  class Table < Component
    class << self
      def kind = :table

      def inherited(subclass)
        super
        subclass.ensure_registered!
      end

      # Column block DSL — captures column definitions via method_missing
      def columns(&block)
        if block
          ensure_registered!
          builder = ColumnBuilder.new
          builder.instance_eval(&block)
          _columns.concat(builder.definitions)
        end
        _columns
      end

      def primary_key(*cols)
        cols.empty? ? _primary_key : (@primary_key = cols)
      end

      def index(name, cols = [])
        ensure_registered!
        _indexes << { name: name, columns: Array(cols) }
      end

      def foreign_key(column, references:)
        ensure_registered!
        _foreign_keys << { column: column, references: references }
      end

      def trigger(name, description)
        ensure_registered!
        _triggers << { name: name, description: description }
      end

      def concern(*names)
        names.empty? ? _concerns : (ensure_registered!; _concerns.concat(names))
      end

      def _columns      = (@columns      ||= [])
      def _primary_key  = (@primary_key  ||= [])
      def _indexes      = (@indexes      ||= [])
      def _foreign_keys = (@foreign_keys ||= [])
      def _triggers     = (@triggers     ||= [])
      def _concerns     = (@concerns     ||= [])
    end

    # Captures column definitions inside a `columns { }` block
    class ColumnBuilder
      attr_reader :definitions

      def initialize
        @definitions = []
      end

      def method_missing(name, type = nil, **opts)
        return super unless type

        @definitions << { name: name, type: type, **opts }
      end

      def respond_to_missing?(name, include_private = false)
        true
      end
    end
  end

  class Token < Component
    class << self
      def kind = :token

      def inherited(subclass)
        super
        subclass.ensure_registered!
      end

      def value(name, val)
        ensure_registered!
        _values[name] = val
      end

      def mode(name, **vals)
        ensure_registered!
        _modes[name] = vals
      end

      def scale(**entries)
        ensure_registered!
        _scale.merge!(entries)
      end

      def _values = (@values ||= {})
      def _modes  = (@modes  ||= {})
      def _scale  = (@scale  ||= {})
    end
  end

  class Screen < Component
    class << self
      def kind = :screen

      def inherited(subclass)
        super
        subclass.ensure_registered!
      end

      def tab(name = nil)
        name ? (@tab = name; ensure_registered!) : @tab
      end

      def modal(bool = true)
        @modal = bool
        ensure_registered!
      end

      def modal?
        @modal || false
      end

      def empty_state(text = nil)
        text ? (@empty_state = text; ensure_registered!) : @empty_state
      end

      def loading_state(text = nil)
        text ? (@loading_state = text; ensure_registered!) : @loading_state
      end

      def error_state(text = nil)
        text ? (@error_state = text; ensure_registered!) : @error_state
      end

      def view_modes(*modes)
        modes.empty? ? _view_modes : (ensure_registered!; _view_modes.concat(modes))
      end

      def overflow(strategy, **opts)
        ensure_registered!
        _overflow << { strategy: strategy, **opts }
      end

      def interaction(*names)
        names.empty? ? _interactions : (ensure_registered!; _interactions.concat(names))
      end

      def _view_modes   = (@view_modes   ||= [])
      def _overflow     = (@overflow     ||= [])
      def _interactions = (@interactions ||= [])
    end
  end

  class Animation < Component
    class << self
      def kind = :animation

      def inherited(subclass)
        super
        subclass.ensure_registered!
      end

      def duration(name, ms)
        ensure_registered!
        _durations[name] = ms
      end

      def curve(name, val)
        ensure_registered!
        _curves[name] = val
      end

      def spring(name, **opts)
        ensure_registered!
        _springs[name] = opts
      end

      def respects(*prefs)
        prefs.empty? ? _respects : (ensure_registered!; _respects.concat(prefs))
      end

      def _durations = (@durations ||= {})
      def _curves    = (@curves    ||= {})
      def _springs   = (@springs   ||= {})
      def _respects  = (@respects  ||= [])
    end
  end
end
