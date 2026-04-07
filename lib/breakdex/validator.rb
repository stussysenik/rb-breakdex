# frozen_string_literal: true

module Breakdex
  # Validates cross-references across all edge types.
  # Checks that every target referenced by a relationship actually exists in the Registry.
  class Validator
    EDGE_TYPES = %i[depends_on writes_to reads_from renders_with
                    edited_by configured_by touches breaks_if validated_by].freeze

    Result = Data.define(:warnings, :count)
    Warning = Data.define(:source, :relationship, :target, :message)

    def validate
      warnings = []

      Registry.all.each do |comp|
        # Standard relationship edges
        EDGE_TYPES.each do |rel|
          accessor = :"_#{rel}"
          next unless comp.respond_to?(accessor)

          comp.public_send(accessor).each do |target|
            target_str = target.to_s
            unless Registry.find(target_str) || external_target?(target_str)
              warnings << Warning.new(
                source: comp.name,
                relationship: rel.to_s,
                target: target_str,
                message: "Target '#{target_str}' not found in Registry"
              )
            end
          end
        end

        # Table foreign_key edges
        if comp.respond_to?(:_foreign_keys)
          comp._foreign_keys.each do |fk|
            target_str = fk[:references].to_s
            unless Registry.find(target_str) || external_target?(target_str)
              warnings << Warning.new(
                source: comp.name,
                relationship: "foreign_key",
                target: target_str,
                message: "Foreign key target '#{target_str}' not found in Registry"
              )
            end
          end
        end
      end

      # Sort warnings deterministically for stable output
      warnings.sort_by! { |w| [w.source, w.relationship, w.target] }

      # Log warnings to stderr
      warnings.each do |w|
        $stderr.puts "[WARN] #{w.source} -> #{w.relationship} -> #{w.target}: #{w.message}"
      end

      Result.new(warnings: warnings, count: warnings.size)
    end

    # Serialize result to a JSON-compatible hash with sorted keys.
    def self.result_to_hash(result)
      {
        "count" => result.count,
        "warnings" => result.warnings.map { |w|
          {
            "message" => w.message,
            "relationship" => w.relationship,
            "source" => w.source,
            "target" => w.target
          }
        }
      }
    end

    private

    # Some targets are external dependencies (libraries, tools, platforms)
    # that are not registered as components. These are not validation errors.
    def external_target?(target)
      # Targets that are clearly external (lowercase, no module nesting)
      # are expected to be unregistered — they represent libraries, tools, etc.
      # We only warn about targets that look like they should be registered components.
      false
    end
  end
end
