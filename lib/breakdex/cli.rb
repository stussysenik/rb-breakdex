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
      contracts_data = Registry.export_contracts

      if options[:format] == "json"
        require "json"
        # Convert symbols to strings for JSON
        json_data = contracts_data.map do |c|
          c.transform_keys(&:to_s).transform_values do |v|
            v.is_a?(Array) ? v.map(&:to_s) : v&.to_s
          end
        end
        puts JSON.pretty_generate(json_data)
      else
        contracts_data.sort_by { |c| c[:name].to_s }.each do |c|
          puts format("  %-45s %-10s reads:%-2d writes:%-2d",
            c[:name], c[:kind],
            c[:reads]&.count || 0,
            c[:writes]&.count || 0)
        end
      end
    end
  end
end
