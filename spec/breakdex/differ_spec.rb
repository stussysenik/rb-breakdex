# frozen_string_literal: true

require "spec_helper"
require "breakdex/differ"
require "json"

RSpec.describe Breakdex::Differ do
  subject(:differ) { described_class.new }

  describe "#diff" do
    it "returns nil when previous_json is nil" do
      result = differ.diff(nil, { "components" => [], "edges" => [] })
      expect(result).to be_nil
    end

    it "detects added components" do
      previous = { "components" => [], "edges" => [] }
      current = {
        "components" => [{ "name" => "NewComponent", "kind" => "feature" }],
        "edges" => []
      }

      result = differ.diff(JSON.generate(previous), current)
      expect(result["components"]["added"].length).to eq(1)
      expect(result["components"]["added"].first["name"]).to eq("NewComponent")
      expect(result["components"]["removed"]).to be_empty
      expect(result["components"]["modified"]).to be_empty
    end

    it "detects removed components" do
      previous = {
        "components" => [{ "name" => "OldComponent", "kind" => "feature" }],
        "edges" => []
      }
      current = { "components" => [], "edges" => [] }

      result = differ.diff(JSON.generate(previous), current)
      expect(result["components"]["removed"].length).to eq(1)
      expect(result["components"]["removed"].first["name"]).to eq("OldComponent")
      expect(result["components"]["added"]).to be_empty
    end

    it "detects modified components" do
      previous = {
        "components" => [{ "name" => "MyComponent", "kind" => "feature", "cluster" => "A" }],
        "edges" => []
      }
      current = {
        "components" => [{ "name" => "MyComponent", "kind" => "feature", "cluster" => "B" }],
        "edges" => []
      }

      result = differ.diff(JSON.generate(previous), current)
      expect(result["components"]["modified"].length).to eq(1)
      mod = result["components"]["modified"].first
      expect(mod["name"]).to eq("MyComponent")
      expect(mod["changed_fields"].length).to eq(1)
      expect(mod["changed_fields"].first["field"]).to eq("cluster")
      expect(mod["changed_fields"].first["from"]).to eq("A")
      expect(mod["changed_fields"].first["to"]).to eq("B")
    end

    it "detects unchanged components" do
      comp = { "name" => "Stable", "kind" => "service" }
      previous = { "components" => [comp], "edges" => [] }
      current = { "components" => [comp.dup], "edges" => [] }

      result = differ.diff(JSON.generate(previous), current)
      expect(result["components"]["added"]).to be_empty
      expect(result["components"]["removed"]).to be_empty
      expect(result["components"]["modified"]).to be_empty
    end

    it "detects added edges" do
      previous = { "components" => [], "edges" => [] }
      current = {
        "components" => [],
        "edges" => [{ "from" => "A", "to" => "B", "type" => "depends_on" }]
      }

      result = differ.diff(JSON.generate(previous), current)
      expect(result["edges"]["added"].length).to eq(1)
      expect(result["edges"]["removed"]).to be_empty
    end

    it "detects removed edges" do
      previous = {
        "components" => [],
        "edges" => [{ "from" => "A", "to" => "B", "type" => "depends_on" }]
      }
      current = { "components" => [], "edges" => [] }

      result = differ.diff(JSON.generate(previous), current)
      expect(result["edges"]["removed"].length).to eq(1)
      expect(result["edges"]["added"]).to be_empty
    end

    it "handles a complex mixed diff scenario" do
      previous = {
        "components" => [
          { "name" => "Alpha", "kind" => "feature" },
          { "name" => "Beta", "kind" => "service", "cluster" => "Old" },
          { "name" => "Gamma", "kind" => "plugin" }
        ],
        "edges" => [
          { "from" => "Alpha", "to" => "Beta", "type" => "depends_on" },
          { "from" => "Beta", "to" => "Gamma", "type" => "reads_from" }
        ]
      }
      current = {
        "components" => [
          { "name" => "Alpha", "kind" => "feature" },
          { "name" => "Beta", "kind" => "service", "cluster" => "New" },
          { "name" => "Delta", "kind" => "system" }
        ],
        "edges" => [
          { "from" => "Alpha", "to" => "Beta", "type" => "depends_on" },
          { "from" => "Alpha", "to" => "Delta", "type" => "touches" }
        ]
      }

      result = differ.diff(JSON.generate(previous), current)

      expect(result["components"]["added"].map { |c| c["name"] }).to eq(["Delta"])
      expect(result["components"]["removed"].map { |c| c["name"] }).to eq(["Gamma"])
      expect(result["components"]["modified"].length).to eq(1)
      expect(result["components"]["modified"].first["name"]).to eq("Beta")

      expect(result["edges"]["added"].length).to eq(1)
      expect(result["edges"]["removed"].length).to eq(1)
    end
  end
end
