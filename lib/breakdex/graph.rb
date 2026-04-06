# frozen_string_literal: true

module Breakdex
  # Directed dependency graph built from Registry declarations.
  # Supports upstream/downstream traversal and blast radius computation.
  class Graph
    Edge = Data.define(:from, :to, :type)

    UPSTREAM_EDGE_TYPES = %i[depends_on reads_from configured_by].freeze
    ALL_EDGE_TYPES = %i[depends_on writes_to reads_from renders_with
                        edited_by configured_by touches breaks_if validated_by
                        foreign_key].freeze

    def initialize
      @edges = build_edges
      @forward = group_edges_by(:from) # from → [to, ...]
      @reverse = group_edges_by(:to)   # to → [from, ...]
    end

    attr_reader :edges

    # All components this component depends on (transitive).
    # Follows depends_on, reads_from, configured_by edges.
    def upstream(name)
      traverse(name, @forward, UPSTREAM_EDGE_TYPES)
    end

    # All components that depend on this target (transitive).
    # Follows all relationship types in reverse.
    def downstream(name)
      traverse(name, @reverse)
    end

    # Components affected by changing the target, ranked by directness.
    # Components with explicit breaks_if are ranked first.
    def blast_radius(target)
      direct = Set.new
      transitive = Set.new

      # 1. Components that explicitly break_if mentioning the target
      Registry.all.each do |comp|
        comp._breaks_if.each do |trigger|
          direct << comp.name if trigger.to_s.include?(target.to_s)
        end
      end

      # 2. Components that read/write/depend on the target
      Registry.all.each do |comp|
        ALL_EDGE_TYPES.each do |rel|
          accessor = :"_#{rel}"
          next unless comp.respond_to?(accessor)

          targets = comp.public_send(accessor)
          if targets.is_a?(Array) && targets.any? { |t| t.to_s == target.to_s }
            transitive << comp.name
          end
        end

        # Check Table foreign_keys
        if comp.respond_to?(:_foreign_keys)
          comp._foreign_keys.each do |fk|
            transitive << comp.name if fk[:references].to_s == target.to_s
          end
        end
      end

      # 3. Special case: "app_router" — include all components with routes
      if target.to_s == "app_router"
        Registry.all.each do |comp|
          transitive << comp.name unless comp._routes.empty?
        end
      end

      # 4. Expand transitively downstream from direct + transitive hits
      all_hits = direct | transitive
      all_hits.each do |name|
        downstream(name).each { |d| transitive << d }
      end

      # Rank: direct first, then transitive (excluding direct)
      ranked_direct = direct.map { |n| { name: n, risk: :direct } }
      ranked_transitive = (transitive - direct).map { |n| { name: n, risk: :transitive } }

      ranked_direct + ranked_transitive
    end

    # Detect circular dependencies via DFS.
    def cycles
      found = []
      visited = Set.new
      on_stack = Set.new
      path = []

      all_nodes.each do |node|
        next if visited.include?(node)

        dfs_cycles(node, visited, on_stack, path, found)
      end

      found.uniq { |cycle| cycle.sort }
    end

    private

    def build_edges
      edges = []
      Registry.all.each do |comp|
        # Standard relationship edges
        (ALL_EDGE_TYPES - [:foreign_key]).each do |rel|
          accessor = :"_#{rel}"
          next unless comp.respond_to?(accessor)

          comp.public_send(accessor).each do |target|
            edges << Edge.new(from: comp.name, to: target.to_s, type: rel)
          end
        end

        # Table foreign_key edges
        if comp.respond_to?(:_foreign_keys)
          comp._foreign_keys.each do |fk|
            edges << Edge.new(from: comp.name, to: fk[:references].to_s, type: :foreign_key)
          end
        end
      end
      edges
    end

    def group_edges_by(direction)
      result = Hash.new { |h, k| h[k] = [] }
      @edges.each do |edge|
        key = edge.public_send(direction)
        other = direction == :from ? edge.to : edge.from
        result[key] << { node: other, type: edge.type }
      end
      result
    end

    def traverse(start, adjacency, filter_types = nil)
      visited = Set.new
      queue = [start]

      until queue.empty?
        current = queue.shift
        neighbors = adjacency[current] || []

        neighbors.each do |neighbor|
          next if filter_types && !filter_types.include?(neighbor[:type])
          next if visited.include?(neighbor[:node])

          visited << neighbor[:node]
          queue << neighbor[:node]
        end
      end

      visited.to_a
    end

    def all_nodes
      nodes = Set.new
      @edges.each do |e|
        nodes << e.from
        nodes << e.to
      end
      nodes
    end

    def dfs_cycles(node, visited, on_stack, path, found)
      visited << node
      on_stack << node
      path << node

      (@forward[node] || []).each do |neighbor|
        target = neighbor[:node]
        if on_stack.include?(target)
          # Found cycle: extract from target to current
          cycle_start = path.index(target)
          found << path[cycle_start..].dup if cycle_start
        elsif !visited.include?(target)
          dfs_cycles(target, visited, on_stack, path, found)
        end
      end

      path.pop
      on_stack.delete(node)
    end
  end
end
