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
end
