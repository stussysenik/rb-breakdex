# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module Breakdex
  # LLM inference engine that reads the DSL's semantic knowledge graph
  # and answers natural language questions via OpenAI-compatible API providers.
  #
  # Supported providers:
  #   - NVIDIA NIM (build.nvidia.com)  — env: NVIDIA_NIM_API_KEY
  #   - OpenAI-compatible (any)        — env: INFERENCE_API_KEY + INFERENCE_ENDPOINT
  #
  # Hybrid approach:
  #   1. Keyword engine finds relevant components (fast, free, offline)
  #   2. Serializes their contracts + semantics as structured context
  #   3. Sends to LLM provider for reasoning over the architecture
  #
  # Usage:
  #   engine = Breakdex::Inference.new
  #   engine.ask("explain the sync flow end-to-end")
  class Inference
    PROVIDERS = {
      nim: {
        endpoint: "https://integrate.api.nvidia.com/v1/chat/completions",
        default_model: "nvidia/llama-3.3-nemotron-super-49b-v1",
        env_key: "NVIDIA_NIM_API_KEY"
      },
      openai: {
        endpoint: "https://api.openai.com/v1/chat/completions",
        default_model: "gpt-4o-mini",
        env_key: "OPENAI_API_KEY"
      },
      custom: {
        endpoint: nil, # set via INFERENCE_ENDPOINT
        default_model: nil, # set via INFERENCE_MODEL
        env_key: "INFERENCE_API_KEY"
      }
    }.freeze

    MAX_CONTEXT_COMPONENTS = 15

    def initialize(provider: nil, api_key: nil, model: nil, endpoint: nil)
      @provider = detect_provider(provider, api_key)
      config = PROVIDERS[@provider]

      @api_key = api_key || ENV[config[:env_key]] || ENV["INFERENCE_API_KEY"]
      @endpoint = endpoint || ENV["INFERENCE_ENDPOINT"] || config[:endpoint]
      @model = model || ENV["INFERENCE_MODEL"] || config[:default_model]
      @query_engine = QueryEngine.new

      raise "No API key found. Set NVIDIA_NIM_API_KEY, OPENAI_API_KEY, or INFERENCE_API_KEY" unless @api_key
      raise "No endpoint configured. Set INFERENCE_ENDPOINT for custom providers" unless @endpoint
    end

    private

    def detect_provider(explicit, api_key)
      return explicit if explicit && PROVIDERS.key?(explicit)

      key = api_key || ENV["NVIDIA_NIM_API_KEY"] || ENV["OPENAI_API_KEY"] || ENV["INFERENCE_API_KEY"]
      return :nim if key&.start_with?("nvapi-")
      return :openai if ENV["OPENAI_API_KEY"]
      return :custom if ENV["INFERENCE_API_KEY"]

      :nim # default
    end

    public

    # Ask a natural language question about the architecture.
    # Returns a streamed or complete response string.
    def ask(question, stream: false, &block)
      # 1. Find relevant components via keyword matching
      relevant = find_relevant_components(question)

      # 2. Build structured context from the DSL
      context = build_context(relevant, question)

      # 3. Send to NIM for inference
      if stream && block_given?
        stream_completion(context, question, &block)
      else
        complete(context, question)
      end
    end

    # Explain a concept by tracing through the graph.
    def explain(topic)
      ask("Explain #{topic} end-to-end. Trace through the architecture from user action to database and back. Be specific about which components, tables, and providers are involved.")
    end

    # Generate guidance for building something new.
    def guide(action)
      ask("I need to #{action}. What components, tables, screens, tokens, and patterns should I use? Give me a step-by-step implementation guide grounded in the existing architecture.")
    end

    private

    def find_relevant_components(question)
      # Combine results from all search methods
      by_semantics = Registry.search_semantics(question).first(8)
      by_answers = Registry.search_answers(question.split(/[\s\-_,?.!]+/)).first(5)
      by_states = Registry.search_states(question.split.last || "").first(3)

      # Deduplicate by component name
      seen = Set.new
      relevant = []

      (by_semantics + by_answers + by_states).each do |r|
        name = r[:component]
        next if seen.include?(name)

        seen << name
        comp = Registry.find(name)
        relevant << comp if comp
      end

      # If few results, add graph neighbors for context
      if relevant.size < 5
        graph = Graph.new
        relevant.first(3).each do |comp|
          graph.upstream(comp.name).first(3).each do |neighbor_name|
            neighbor = Registry.find(neighbor_name)
            if neighbor && !seen.include?(neighbor.name)
              seen << neighbor.name
              relevant << neighbor
            end
          end
        end
      end

      # Always include BreakdexIdentity for product context
      identity = Registry.find("Breakdex::Identity::BreakdexIdentity")
      if identity && !seen.include?(identity.name)
        relevant.unshift(identity)
      end

      relevant.first(MAX_CONTEXT_COMPONENTS)
    end

    def build_context(components, question)
      sections = []

      sections << "# Breakdex Architecture Knowledge Base"
      sections << ""
      sections << "Breakdex is a video-first spaced-repetition practice engine for breakdancers."
      sections << "Flutter/Dart app with Drift SQLite (20 tables, schema v14), Riverpod (100+ providers),"
      sections << "GoRouter (5 tabs), FSRS 2.0 scheduling, and multi-provider cloud sync."
      sections << ""
      sections << "## Relevant Components (#{components.size} of #{Registry.all.count} total)"
      sections << ""

      components.each do |comp|
        sections << serialize_component(comp)
        sections << ""
      end

      # Add summary stats
      sections << "## System Stats"
      sections << "- Total components: #{Registry.all.count}"
      sections << "- Tables: #{Registry.tables.count}"
      sections << "- Screens: #{Registry.screens.count} (#{Registry.tab_screens.count} tabs, #{Registry.modal_screens.count} modals)"
      sections << "- Tokens: #{Registry.tokens.count}"
      sections << "- Animations: #{Registry.animations.count}"
      sections << "- Graph edges: #{Graph.new.edges.count}"

      sections.join("\n")
    end

    def serialize_component(comp)
      lines = []
      lines << "### #{comp.name} (#{comp.kind})"
      lines << "**Purpose:** #{comp._purpose}" if comp._purpose
      lines << "**Semantics:** #{comp.semantics}" if comp.semantics

      # Structural relationships
      lines << "- depends_on: #{comp._depends_on.join(", ")}" unless comp._depends_on.empty?
      lines << "- reads_from: #{comp._reads_from.join(", ")}" unless comp._reads_from.empty?
      lines << "- writes_to: #{comp._writes_to.join(", ")}" unless comp._writes_to.empty?
      lines << "- routes: #{comp._routes.join(", ")}" unless comp._routes.empty?
      lines << "- configured_by: #{comp._configured_by.join(", ")}" unless comp._configured_by.empty?
      lines << "- breaks_if: #{comp._breaks_if.join(", ")}" unless comp._breaks_if.empty?

      # Semantic data
      comp._answers.each do |q, a|
        answer_str = a.is_a?(Hash) ? a.map { |k, v| "#{k}: #{v}" }.join("; ") : a.to_s
        lines << "- Q: #{q} → #{answer_str}"
      end

      comp._states.each do |condition, behavior|
        lines << "- when #{condition}: #{behavior.map { |k, v| "#{k}=#{v}" }.join(", ")}"
      end

      comp._invariants.each do |inv|
        lines << "- invariant: #{inv[:rule]} (enforced by: #{inv[:enforced_by]})"
      end

      comp._preferences.each do |pref|
        lines << "- prefer #{pref[:use]} over #{pref[:over]} — #{pref[:reason]}"
      end

      # Type-specific data
      if comp.kind == :table && comp.respond_to?(:_columns)
        col_names = comp._columns.map { |c| "#{c[:name]}(#{c[:type]})" }.join(", ")
        lines << "- columns: #{col_names}"
        lines << "- concerns: #{comp._concerns.join(", ")}" unless comp._concerns.empty?
      end

      if comp.kind == :token && comp.respond_to?(:_values)
        lines << "- values: #{comp._values.first(8).map { |k, v| "#{k}=#{v}" }.join(", ")}"
      end

      if comp.kind == :screen
        lines << "- tab: #{comp.tab}" if comp.tab
        lines << "- modal: true" if comp.modal?
        lines << "- view_modes: #{comp._view_modes.join(", ")}" unless comp._view_modes.empty?
        lines << "- interactions: #{comp._interactions.join(", ")}" unless comp._interactions.empty?
        lines << "- empty_state: #{comp.empty_state}" if comp.empty_state
      end

      if comp.kind == :animation && comp.respond_to?(:_durations)
        lines << "- durations: #{comp._durations.map { |k, v| "#{k}=#{v}ms" }.join(", ")}" unless comp._durations.empty?
        lines << "- curves: #{comp._curves.map { |k, v| "#{k}=#{v}" }.join(", ")}" unless comp._curves.empty?
        lines << "- springs: #{comp._springs.keys.join(", ")}" unless comp._springs.empty?
        lines << "- respects: #{comp._respects.join(", ")}" unless comp._respects.empty?
      end

      lines.join("\n")
    end

    def complete(context, question)
      messages = [
        {
          role: "system",
          content: "You are an expert architecture assistant for the Breakdex app. " \
                   "Answer questions using ONLY the architecture knowledge base provided. " \
                   "Be specific — reference exact component names, table names, column names, " \
                   "routes, and providers. Trace through the dependency graph when explaining flows. " \
                   "If the knowledge base doesn't contain enough info, say so. " \
                   "Keep answers concise and grounded in the DSL data."
        },
        {
          role: "user",
          content: "#{context}\n\n---\n\n**Question:** #{question}"
        }
      ]

      body = {
        model: @model,
        messages: messages,
        temperature: 0.2,
        max_tokens: 1024
      }

      response = http_post(body)
      data = JSON.parse(response.body)

      if data["error"]
        raise "NIM API error: #{data["error"]["message"]}"
      end

      data.dig("choices", 0, "message", "content") || "No response generated."
    end

    def stream_completion(context, question, &block)
      messages = [
        {
          role: "system",
          content: "You are an expert architecture assistant for the Breakdex app. " \
                   "Answer questions using ONLY the architecture knowledge base provided. " \
                   "Be specific — reference exact component names, table names, column names, " \
                   "routes, and providers. Trace through the dependency graph when explaining flows. " \
                   "Keep answers concise and grounded in the DSL data."
        },
        {
          role: "user",
          content: "#{context}\n\n---\n\n**Question:** #{question}"
        }
      ]

      body = {
        model: @model,
        messages: messages,
        temperature: 0.2,
        max_tokens: 1024,
        stream: true
      }

      uri = URI(@endpoint)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.read_timeout = 60

      request = Net::HTTP::Post.new(uri.path)
      request["Authorization"] = "Bearer #{@api_key}"
      request["Content-Type"] = "application/json"
      request.body = JSON.generate(body)

      full_response = +""

      http.request(request) do |response|
        response.read_body do |chunk|
          chunk.each_line do |line|
            line = line.strip
            next if line.empty? || line == "data: [DONE]"
            next unless line.start_with?("data: ")

            json_str = line.sub("data: ", "")
            begin
              data = JSON.parse(json_str)
              delta = data.dig("choices", 0, "delta", "content")
              if delta
                full_response << delta
                block.call(delta)
              end
            rescue JSON::ParserError
              # Skip malformed chunks
            end
          end
        end
      end

      full_response
    end

    def http_post(body)
      uri = URI(@endpoint)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.read_timeout = 60

      request = Net::HTTP::Post.new(uri.path)
      request["Authorization"] = "Bearer #{@api_key}"
      request["Content-Type"] = "application/json"
      request.body = JSON.generate(body)

      http.request(request)
    end
  end
end
