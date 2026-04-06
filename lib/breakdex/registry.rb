# frozen_string_literal: true

module Breakdex
  # Global registry of all architecture components.
  # Populated automatically when DSL classes are defined.
  module Registry
    @components = {}

    class << self
      def register(component)
        @components[component.name] = component
      end

      def find(name)
        @components[name]
      end

      def all
        @components.values
      end

      def features
        by_kind(:feature)
      end

      def services
        by_kind(:service)
      end

      def plugins
        by_kind(:plugin)
      end

      def themes
        by_kind(:theme)
      end

      def systems
        by_kind(:system)
      end

      def clusters
        all.filter_map(&:cluster).uniq
      end

      def depending_on(target)
        all.select { |c| c._depends_on.include?(target) }
      end

      def contracts_reading(target)
        all.select { |c| c._reads_from.include?(target) }
      end

      def contracts_writing(target)
        all.select { |c| c._writes_to.include?(target) }
      end

      def export_contracts
        all.map(&:contract)
      end

      def reset!
        @components = {}
      end

      # Re-register all Component subclasses found in ObjectSpace.
      # Useful after reset! when classes are already defined.
      def reload!
        reset!
        ObjectSpace.each_object(Class) do |klass|
          next unless klass < Component && klass != Component
          next if [Feature, Service, Plugin, Theme, System].include?(klass)
          next unless klass.name # skip anonymous test classes

          register(klass)
        end
      end

      private

      def by_kind(kind)
        all.select { |c| c.kind == kind }
      end
    end
  end
end
