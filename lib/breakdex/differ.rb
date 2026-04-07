# frozen_string_literal: true

module Breakdex
  # Compares previous export JSON against current export data to produce a structured diff.
  # Returns nil if no previous export exists.
  class Differ
    # @param previous_json [String, nil] JSON string of the previous export, or nil
    # @param current_data [Hash] Current export data (components + edges)
    # @return [Hash, nil] Structured diff, or nil if no previous export
    def diff(previous_json, current_data)
      return nil if previous_json.nil?

      require "json"
      previous_data = JSON.parse(previous_json)

      {
        "components" => diff_components(
          previous_data["components"] || [],
          current_data["components"] || []
        ),
        "edges" => diff_edges(
          previous_data["edges"] || [],
          current_data["edges"] || []
        )
      }
    end

    private

    def diff_components(prev_list, curr_list)
      prev_by_name = prev_list.each_with_object({}) { |c, h| h[c["name"]] = c }
      curr_by_name = curr_list.each_with_object({}) { |c, h| h[c["name"]] = c }

      prev_names = prev_by_name.keys.sort
      curr_names = curr_by_name.keys.sort

      added = (curr_names - prev_names).sort.map { |n| curr_by_name[n] }
      removed = (prev_names - curr_names).sort.map { |n| prev_by_name[n] }

      modified = []
      (prev_names & curr_names).sort.each do |name|
        old_comp = prev_by_name[name]
        new_comp = curr_by_name[name]
        next if old_comp == new_comp

        changed_fields = []
        all_keys = (old_comp.keys + new_comp.keys).uniq.sort
        all_keys.each do |key|
          next if old_comp[key] == new_comp[key]

          changed_fields << {
            "field" => key,
            "from" => old_comp[key],
            "to" => new_comp[key]
          }
        end

        modified << { "name" => name, "changed_fields" => changed_fields }
      end

      {
        "added" => added,
        "removed" => removed,
        "modified" => modified
      }
    end

    def diff_edges(prev_list, curr_list)
      # Normalize edges to comparable format
      prev_set = prev_list.map { |e| edge_key(e) }.sort
      curr_set = curr_list.map { |e| edge_key(e) }.sort

      prev_lookup = prev_list.each_with_object({}) { |e, h| h[edge_key(e)] = e }
      curr_lookup = curr_list.each_with_object({}) { |e, h| h[edge_key(e)] = e }

      added = (curr_set - prev_set).sort.map { |k| curr_lookup[k] }
      removed = (prev_set - curr_set).sort.map { |k| prev_lookup[k] }

      {
        "added" => added,
        "removed" => removed
      }
    end

    def edge_key(edge)
      "#{edge["from"]}->#{edge["to"]}:#{edge["type"]}"
    end
  end
end
