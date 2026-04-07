# frozen_string_literal: true

require "thor"
require_relative "../breakdex"
require_relative "architecture"

module Breakdex
  class CLI < Thor
    CLUSTER_TYPES = {
      "Arsenal" => "spine",
      "ReviewEngine" => "spine",
      "FlowGraph" => "plugin",
      "Analytics" => "island",
      "SyncInfrastructure" => "cross-cutting",
      "DesignSystem" => "cross-cutting",
      "NativeBridge" => "plugin",
      "Experimental" => "island"
    }.freeze

    desc "graph", "Export the dependency graph"
    method_option :format, type: :string, default: "table", desc: "Output format: table or json"
    def graph
      g = Graph.new

      if options[:format] == "json"
        require "json"
        edges = g.edges.sort_by { |e| [e.from, e.to, e.type.to_s] }.map do |e|
          { "from" => e.from, "to" => e.to, "type" => e.type.to_s }
        end
        cycles = g.cycles.map { |c| c.sort }.sort
        data = { "cycles" => cycles, "edges" => edges }
        puts JSON.pretty_generate(data)
      else
        g.edges.sort_by { |e| [e.from, e.to, e.type.to_s] }.each do |e|
          puts "  #{e.from} -> #{e.to} (#{e.type})"
        end
        detected_cycles = g.cycles
        unless detected_cycles.empty?
          puts
          puts "Cycles detected:"
          detected_cycles.each { |c| puts "  #{c.join(" -> ")}" }
        end
      end
    end

    desc "stats", "Show system statistics"
    method_option :format, type: :string, default: "table", desc: "Output format: table or json"
    def stats
      g = Graph.new
      all_comps = Registry.all

      total_components = all_comps.count
      total_tables     = Registry.tables.count
      total_screens    = Registry.screens.count
      total_tokens     = Registry.tokens.count
      total_animations = Registry.animations.count
      total_edges      = g.edges.count
      detected_cycles  = g.cycles
      total_cycles     = detected_cycles.count

      # Cluster breakdown
      cluster_data = {}
      Registry.clusters.sort.each do |cluster|
        comps = all_comps.select { |c| c.cluster == cluster }
        kinds = comps.map { |c| c.kind.to_s }.uniq.sort
        cluster_data[cluster] = { "count" => comps.count, "kinds" => kinds }
      end

      # Edge type breakdown
      edge_type_data = {}
      g.edges.each do |e|
        key = e.type.to_s
        edge_type_data[key] = (edge_type_data[key] || 0) + 1
      end
      edge_type_data = edge_type_data.sort.to_h

      if options[:format] == "json"
        require "json"
        data = {
          "clusters" => cluster_data,
          "cycles" => total_cycles,
          "edge_types" => edge_type_data,
          "total_animations" => total_animations,
          "total_clusters" => cluster_data.count,
          "total_components" => total_components,
          "total_edges" => total_edges,
          "total_screens" => total_screens,
          "total_tables" => total_tables,
          "total_tokens" => total_tokens
        }
        puts JSON.pretty_generate(data)
      else
        puts "Breakdex System Statistics"
        puts "=" * 40
        puts format("  %-25s %d", "Components:", total_components)
        puts format("  %-25s %d", "Tables:", total_tables)
        puts format("  %-25s %d", "Screens:", total_screens)
        puts format("  %-25s %d", "Tokens:", total_tokens)
        puts format("  %-25s %d", "Animations:", total_animations)
        puts format("  %-25s %d", "Edges:", total_edges)
        puts format("  %-25s %d", "Clusters:", cluster_data.count)
        puts format("  %-25s %d", "Cycles:", total_cycles)
        puts
        puts "Clusters:"
        cluster_data.each do |name, info|
          puts format("  %-25s %d components  [%s]", name, info["count"], info["kinds"].join(", "))
        end
        puts
        puts "Edge Types:"
        edge_type_data.each do |type, count|
          puts format("  %-25s %d", type, count)
        end
      end
    end

    desc "clusters", "List all architecture clusters with type and component count"
    def clusters
      Registry.clusters.sort.each do |cluster|
        components = Registry.all.select { |c| c.cluster == cluster }
        type = CLUSTER_TYPES[cluster] || "unknown"
        puts format("  %-25s %-15s %d components", cluster, "(#{type})", components.count)
      end
    end

    desc "components", "List all registered components"
    method_option :kind, type: :string, desc: "Filter by kind (feature, service, plugin, theme, system)"
    method_option :cluster, type: :string, desc: "Filter by cluster name"
    def components
      comps = Registry.all

      if options[:kind]
        kind_sym = options[:kind].to_sym
        comps = comps.select { |c| c.kind == kind_sym }
      end

      if options[:cluster]
        comps = comps.select { |c| c.cluster == options[:cluster] }
      end

      comps.sort_by(&:name).each do |c|
        puts format("  %-45s %-10s %s", c.name, c.kind, c.cluster || "(top-level)")
      end
    end

    desc "blast_radius TARGET", "Show what is affected by changing TARGET"
    def blast_radius(target)
      graph = Graph.new
      results = graph.blast_radius(target)

      if results.empty?
        puts "No components affected by '#{target}'"
        return
      end

      direct = results.select { |r| r[:risk] == :direct }
      transitive = results.select { |r| r[:risk] == :transitive }

      unless direct.empty?
        puts "DIRECT RISK (explicit breaks_if):"
        direct.each { |r| puts "  ! #{r[:name]}" }
      end

      unless transitive.empty?
        puts "TRANSITIVE (reads/writes/depends):"
        transitive.each { |r| puts "  ~ #{r[:name]}" }
      end
    end

    desc "trace COMPONENT", "Show upstream and downstream dependencies for a component"
    def trace(component_name)
      comp = Registry.find(component_name)
      unless comp
        puts "Component '#{component_name}' not found. Try 'breakdex components' to see all."
        return
      end

      graph = Graph.new

      puts "=== #{comp.name} (#{comp.kind}) ==="
      puts "Purpose: #{comp._purpose}" if comp._purpose
      puts

      up = graph.upstream(comp.name)
      puts "Upstream (#{up.count}):"
      up.each { |name| puts "  <- #{name}" }
      puts

      down = graph.downstream(comp.name)
      puts "Downstream (#{down.count}):"
      down.each { |name| puts "  -> #{name}" }
    end

    desc "contracts", "Show the component/contract registry"
    method_option :format, type: :string, default: "table", desc: "Output format: table or json"
    def contracts
      if options[:format] == "json"
        require "json"
        # Use full_contract for rich JSON export with all semantic metadata
        json_data = Registry.all.sort_by(&:name).map do |comp|
          deep_stringify(comp.full_contract)
        end
        puts JSON.pretty_generate(sort_keys_recursive(json_data))
      else
        contracts_data = Registry.export_contracts
        contracts_data.sort_by { |c| c[:name].to_s }.each do |c|
          puts format("  %-45s %-10s reads:%-2d writes:%-2d",
            c[:name], c[:kind],
            c[:reads]&.count || 0,
            c[:writes]&.count || 0)
        end
      end
    end

    # ── Semantic query commands ──────────────────────────────────────────────

    desc "query QUESTION", "Ask the architecture a natural language question"
    def query(question)
      engine = QueryEngine.new
      results = engine.query(question)

      if results.empty?
        puts "No matches found."
        puts "Try: breakdex what_if <condition> or breakdex how_to <action>"
        return
      end

      results.first(5).each_with_index do |r, i|
        puts "#{i + 1}. #{r[:component]} (#{r[:kind]}) — score: #{format("%.2f", r[:score])}"
        r[:matched_fields].each { |f| puts "   matched: #{f}" }

        comp = Registry.find(r[:component])
        if comp
          puts "   purpose: #{comp._purpose}" if comp._purpose
          puts "   semantics: #{comp.semantics}" if comp.semantics

          # Show relevant answers
          comp._answers.each do |q, a|
            if q.downcase.include?(question.downcase.split.first || "")
              answer_str = a.is_a?(Hash) ? a.map { |k, v| "#{k}: #{v}" }.join(", ") : a.to_s
              puts "   → #{q}"
              puts "     #{answer_str}"
            end
          end
        end

        puts "   upstream: #{r[:upstream].first(3).join(", ")}" unless r[:upstream].empty?
        puts "   downstream: #{r[:downstream].first(3).join(", ")}" unless r[:downstream].empty?
        puts
      end
    end

    desc "what_if CONDITION", "Trace a condition across all components"
    def what_if(condition)
      engine = QueryEngine.new
      results = engine.what_if(condition)

      if results.empty?
        puts "No components declare behavior for '#{condition}'"
        return
      end

      puts "What happens when: #{condition}"
      puts "=" * 60
      results.each do |r|
        puts
        puts "→ #{r[:component]} (#{r[:kind]})"
        puts "  condition: #{r[:condition]}"
        r[:behavior].each do |key, value|
          puts "  #{key}: #{value}"
        end
      end
    end

    desc "how_to ACTION", "Trace what's needed to perform an action"
    def how_to(action)
      engine = QueryEngine.new
      results = engine.how_to(action)

      if results.empty?
        puts "No components answer how to '#{action}'"
        return
      end

      results.first(3).each do |r|
        puts "→ #{r[:component]} (#{r[:kind]}) — score: #{format("%.2f", r[:score])}"
        puts "  Q: #{r[:question]}"

        answer = r[:answer]
        if answer.is_a?(Hash)
          answer.each { |k, v| puts "  #{k}: #{v}" }
        else
          puts "  A: #{answer}"
        end

        unless r[:requires].empty?
          puts "  requires: #{r[:requires].first(5).join(", ")}"
        end

        r[:invariants].each do |inv|
          puts "  invariant: #{inv[:rule]}"
        end

        r[:preferences].each do |pref|
          puts "  prefer: #{pref[:use]} over #{pref[:over]} (#{pref[:reason]})"
        end

        puts
      end
    end

    desc "tables", "List all database table nodes"
    def tables
      Registry.tables.sort_by(&:name).each do |t|
        col_count = t.respond_to?(:_columns) ? t._columns.count : 0
        concerns = t.respond_to?(:_concerns) ? t._concerns.join(", ") : ""
        puts format("  %-45s %d cols  %s", t.name, col_count, concerns)
      end
    end

    desc "tokens", "List all design token nodes"
    def tokens
      Registry.tokens.sort_by(&:name).each do |t|
        val_count = t.respond_to?(:_values) ? t._values.count : 0
        puts format("  %-45s %d values", t.name, val_count)
      end
    end

    desc "screens", "List all screen nodes"
    def screens
      Registry.screens.sort_by(&:name).each do |s|
        tab_str = s.tab ? "(tab: #{s.tab})" : "(modal)"
        routes_str = s._routes.join(", ")
        puts format("  %-45s %-15s %s", s.name, tab_str, routes_str)
      end
    end

    # ── LLM Inference commands ───────────────────────────────────────────────

    desc "ask QUESTION", "Ask the architecture using LLM inference (NVIDIA NIM)"
    method_option :model, type: :string, desc: "NIM model override"
    method_option :no_stream, type: :boolean, default: false, desc: "Disable streaming"
    def ask(question)
      require_relative "inference"
      engine = Inference.new(model: options[:model])

      if options[:no_stream]
        puts engine.ask(question)
      else
        engine.ask(question, stream: true) { |chunk| print chunk }
        puts
      end
    rescue RuntimeError => e
      puts "Error: #{e.message}"
    end

    desc "explain TOPIC", "Explain a concept end-to-end via LLM inference"
    def explain(topic)
      require_relative "inference"
      engine = Inference.new
      engine.ask(
        "Explain #{topic} end-to-end. Trace through the architecture from user action " \
        "to database and back. Be specific about which components, tables, and providers are involved.",
        stream: true
      ) { |chunk| print chunk }
      puts
    rescue RuntimeError => e
      puts "Error: #{e.message}"
    end

    desc "guide ACTION", "Get implementation guidance for an action via LLM"
    def guide(action)
      require_relative "inference"
      engine = Inference.new
      engine.ask(
        "I need to #{action}. What components, tables, screens, tokens, and patterns should I use? " \
        "Give me a step-by-step implementation guide grounded in the existing architecture.",
        stream: true
      ) { |chunk| print chunk }
      puts
    rescue RuntimeError => e
      puts "Error: #{e.message}"
    end

    desc "validate", "Validate all cross-references in the architecture"
    method_option :format, type: :string, default: "table", desc: "Output format: table or json"
    def validate
      result = Validator.new.validate

      if options[:format] == "json"
        require "json"
        puts JSON.pretty_generate(Validator.result_to_hash(result))
      else
        if result.count.zero?
          puts "All cross-references valid."
        else
          puts "#{result.count} validation warning(s):"
          result.warnings.each do |w|
            puts "  #{w.source} -> #{w.relationship} -> #{w.target}: #{w.message}"
          end
        end
      end
    end

    private

    # Recursively convert all symbol keys and symbol/array values to strings
    # for JSON serialization, preserving rich data structures.
    def deep_stringify(obj)
      case obj
      when Hash
        obj.each_with_object({}) do |(k, v), h|
          h[k.to_s] = deep_stringify(v)
        end
      when Array
        obj.map { |v| deep_stringify(v) }
      when Symbol
        obj.to_s
      when Data
        # Handle Data.define instances (e.g. Graph::Edge)
        deep_stringify(obj.to_h)
      else
        obj
      end
    end

    # Recursively sort hash keys for deterministic JSON output (Task 2.7).
    def sort_keys_recursive(obj)
      case obj
      when Hash
        obj.sort_by { |k, _| k.to_s }.to_h.transform_values { |v| sort_keys_recursive(v) }
      when Array
        obj.map { |v| sort_keys_recursive(v) }
      else
        obj
      end
    end
  end
end
