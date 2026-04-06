# frozen_string_literal: true

module Breakdex
  # Semantic query engine for natural-language interrogation of the architecture.
  # Matches questions against component semantic fields and traces through the Graph.
  class QueryEngine
    STOP_WORDS = Registry::STOP_WORDS

    def initialize
      @graph = Graph.new
    end

    # Fuzzy-match a natural language question against all component semantic fields.
    # Returns ranked results with trace paths.
    def query(question)
      keywords = tokenize(question)
      results = []

      Registry.all.each do |comp|
        score = score_component(comp, keywords)
        next if score < 0.3

        upstream = @graph.upstream(comp.name)
        downstream = @graph.downstream(comp.name)

        results << {
          component: comp.name,
          kind: comp.kind,
          score: score,
          matched_fields: matched_fields(comp, keywords),
          upstream: upstream.first(5),
          downstream: downstream.first(5)
        }
      end

      results.sort_by { |r| -r[:score] }
    end

    # Scan all components' _states for matching condition.
    # Returns every component's behavior for that condition.
    def what_if(condition)
      condition_str = condition.to_s.downcase
      results = []

      Registry.all.each do |comp|
        comp._states.each do |key, behavior|
          if key.to_s.downcase.include?(condition_str)
            results << {
              component: comp.name,
              kind: comp.kind,
              condition: key,
              behavior: behavior
            }
          end
        end
      end

      results
    end

    # Scan _answers keys and _provides for action keywords.
    # Returns the requirements chain for performing that action.
    def how_to(action)
      keywords = tokenize(action)
      results = []

      Registry.all.each do |comp|
        comp._answers.each do |question, answer|
          score = word_overlap(keywords, tokenize(question))
          next if score < 0.3

          upstream = @graph.upstream(comp.name)

          results << {
            component: comp.name,
            kind: comp.kind,
            question: question,
            answer: answer,
            score: score,
            requires: upstream.first(10),
            invariants: comp._invariants,
            preferences: comp._preferences
          }
        end
      end

      results.sort_by { |r| -r[:score] }
    end

    private

    def tokenize(text)
      text.to_s.downcase.split(/[\s\-_,?.!'"]+/).reject { |w| STOP_WORDS.include?(w) }
    end

    def word_overlap(query_words, text_words)
      return 0.0 if query_words.empty? || text_words.empty?

      matches = query_words.count { |qw| text_words.any? { |tw| tw.include?(qw) || qw.include?(tw) } }
      matches.to_f / query_words.size
    end

    def score_component(comp, keywords)
      score = 0.0

      # Answers keys: 3x weight
      comp._answers.each_key do |q|
        score += word_overlap(keywords, tokenize(q)) * 3.0
      end

      # Semantics: 2x weight
      score += word_overlap(keywords, tokenize(comp.semantics.to_s)) * 2.0 if comp.semantics

      # Purpose: 1x weight
      score += word_overlap(keywords, tokenize(comp._purpose.to_s)) * 1.0 if comp._purpose

      # States condition names: 2x weight
      comp._states.each_key do |k|
        score += word_overlap(keywords, tokenize(k.to_s)) * 2.0
      end

      score
    end

    def matched_fields(comp, keywords)
      fields = []

      comp._answers.each_key do |q|
        fields << "answers: #{q}" if word_overlap(keywords, tokenize(q)) > 0
      end

      if comp.semantics && word_overlap(keywords, tokenize(comp.semantics.to_s)) > 0
        fields << "semantics"
      end

      if comp._purpose && word_overlap(keywords, tokenize(comp._purpose.to_s)) > 0
        fields << "purpose"
      end

      comp._states.each_key do |k|
        fields << "when_state: #{k}" if word_overlap(keywords, tokenize(k.to_s)) > 0
      end

      fields
    end
  end
end
