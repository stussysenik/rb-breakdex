# frozen_string_literal: true

require "set"

module Breakdex
  # Global registry of all architecture components.
  # Populated automatically when DSL classes are defined.
  module Registry
    STOP_WORDS = Set.new(%w[a the is are do does what when how if to for in on of with and or by]).freeze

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

      # ── New type queries ──

      def tables
        by_kind(:table)
      end

      def tokens
        by_kind(:token)
      end

      def screens
        by_kind(:screen)
      end

      def animations
        by_kind(:animation)
      end

      def tables_with_concern(concern_name)
        tables.select { |t| t._concerns.include?(concern_name) }
      end

      def tab_screens
        screens.select { |s| s.tab }
      end

      def modal_screens
        screens.select { |s| s.modal? }
      end

      # ── Semantic search ──

      def search_answers(keywords)
        keywords = normalize_keywords(keywords)
        results = []
        all.each do |comp|
          comp._answers.each do |question, answer|
            score = word_overlap(keywords, tokenize(question)) * 3.0
            results << { component: comp.name, question: question, answer: answer, score: score } if score > 0
          end
        end
        results.sort_by { |r| -r[:score] }
      end

      def search_states(condition)
        condition_str = condition.to_s.downcase
        results = []
        all.each do |comp|
          comp._states.each do |key, behavior|
            if key.to_s.downcase.include?(condition_str)
              results << { component: comp.name, condition: key, behavior: behavior }
            end
          end
        end
        results
      end

      def search_semantics(keywords)
        keywords = normalize_keywords(keywords)
        results = []
        all.each do |comp|
          score = 0.0
          score += word_overlap(keywords, tokenize(comp._purpose.to_s)) * 1.0
          score += word_overlap(keywords, tokenize(comp.semantics.to_s)) * 2.0
          comp._answers.each_key do |q|
            score += word_overlap(keywords, tokenize(q)) * 3.0
          end
          comp._states.each_key do |k|
            score += word_overlap(keywords, tokenize(k.to_s)) * 2.0
          end
          results << { component: comp.name, score: score } if score > 0.3
        end
        results.sort_by { |r| -r[:score] }
      end

      def reset!
        @components = {}
      end

      # Re-register all Component subclasses found in ObjectSpace.
      # Useful after reset! when classes are already defined.
      def reload!
        reset!
        base_types = [Feature, Service, Plugin, Theme, System, Table, Token, Screen, Animation]
        ObjectSpace.each_object(Class) do |klass|
          next unless klass < Component && klass != Component
          next if base_types.include?(klass)
          next unless klass.name # skip anonymous test classes

          register(klass)
        end
      end

      private

      def normalize_keywords(input)
        words = input.is_a?(Array) ? input : input.to_s.split(/[\s\-_]+/)
        words.map(&:downcase).reject { |w| STOP_WORDS.include?(w) }
      end

      def tokenize(text)
        text.to_s.downcase.split(/[\s\-_,?.!]+/).reject { |w| STOP_WORDS.include?(w) }
      end

      def word_overlap(query_words, text_words)
        return 0.0 if query_words.empty? || text_words.empty?

        matches = query_words.count { |qw| text_words.any? { |tw| tw.include?(qw) || qw.include?(tw) } }
        matches.to_f / query_words.size
      end

      def by_kind(kind)
        all.select { |c| c.kind == kind }
      end
    end
  end
end
