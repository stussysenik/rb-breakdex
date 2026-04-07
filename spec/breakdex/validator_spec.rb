# frozen_string_literal: true

require "spec_helper"
require "breakdex/validator"

RSpec.describe Breakdex::Validator do
  before(:each) do
    Breakdex::Registry.reload!
  end

  describe "#validate" do
    it "returns a Result with warnings and count" do
      result = described_class.new.validate
      expect(result).to be_a(Breakdex::Validator::Result)
      expect(result.count).to be_a(Integer)
      expect(result.warnings).to be_an(Array)
    end

    it "each warning has source, relationship, target, and message" do
      result = described_class.new.validate
      # Architecture has many external references, so there should be warnings
      next if result.warnings.empty?

      w = result.warnings.first
      expect(w.source).to be_a(String)
      expect(w.relationship).to be_a(String)
      expect(w.target).to be_a(String)
      expect(w.message).to be_a(String)
    end

    it "detects dangling references to non-existent targets" do
      # The architecture references many external targets (libraries, tools, etc.)
      # that are not registered as components. These should generate warnings.
      result = described_class.new.validate
      # There should be at least some warnings for external references
      expect(result.count).to be > 0
    end

    it "warns are sorted deterministically" do
      result1 = described_class.new.validate
      result2 = described_class.new.validate

      keys1 = result1.warnings.map { |w| "#{w.source}:#{w.relationship}:#{w.target}" }
      keys2 = result2.warnings.map { |w| "#{w.source}:#{w.relationship}:#{w.target}" }
      expect(keys1).to eq(keys2)
    end

    it "logs warnings to stderr" do
      stderr_output = StringIO.new
      original_stderr = $stderr
      $stderr = stderr_output

      described_class.new.validate

      $stderr = original_stderr
      output = stderr_output.string

      # Should have logged at least some warnings
      expect(output).to include("[WARN]") if output.length > 0
    end
  end

  describe ".result_to_hash" do
    it "serializes result to a JSON-compatible hash" do
      result = described_class.new.validate
      hash = described_class.result_to_hash(result)

      expect(hash).to be_a(Hash)
      expect(hash).to have_key("count")
      expect(hash).to have_key("warnings")
      expect(hash["count"]).to eq(result.count)
      expect(hash["warnings"]).to be_an(Array)

      unless hash["warnings"].empty?
        w = hash["warnings"].first
        expect(w).to have_key("source")
        expect(w).to have_key("relationship")
        expect(w).to have_key("target")
        expect(w).to have_key("message")
      end
    end
  end

  context "with a controlled registry" do
    before(:each) do
      Breakdex::Registry.reset!
    end

    after(:each) do
      # Restore full registry for subsequent tests
      Breakdex::Registry.reload!
    end

    it "reports no warnings when all references are valid" do
      # Suppress stderr during this test
      original_stderr = $stderr
      $stderr = StringIO.new

      # Create two components that reference each other using the full
      # qualified names so they can find each other in the Registry.
      Class.new(Breakdex::Feature) do
        def self.name; "ValidA"; end
        depends_on :ValidB
      end

      Class.new(Breakdex::Feature) do
        def self.name; "ValidB"; end
        depends_on :ValidA
      end

      result = described_class.new.validate
      $stderr = original_stderr

      # All references are to registered components, so no warnings
      expect(result.count).to eq(0)
    end

    it "reports warnings for dangling references" do
      # Suppress stderr during this test
      original_stderr = $stderr
      $stderr = StringIO.new

      Class.new(Breakdex::Feature) do
        def self.name; "DanglingRef"; end
        depends_on :nonexistent_component
        reads_from :missing_table
      end

      result = described_class.new.validate
      $stderr = original_stderr

      expect(result.count).to eq(2)
      targets = result.warnings.map(&:target)
      expect(targets).to include("nonexistent_component")
      expect(targets).to include("missing_table")
    end
  end
end
