# frozen_string_literal: true

require "spec_helper"
require "breakdex/cli"
require "json"

RSpec.describe Breakdex::CLI do
  # Re-register all architecture components before each test.
  # Other specs may have called reset!, so we reload from ObjectSpace.
  before(:each) do
    Breakdex::Registry.reload!
  end

  def run_cli(*args)
    output = StringIO.new
    $stdout = output
    described_class.start(args)
    $stdout = STDOUT
    output.string
  rescue SystemExit
    $stdout = STDOUT
    output.string
  end

  describe "clusters" do
    it "lists all 8 clusters" do
      output = run_cli("clusters")
      expect(output).to include("Arsenal")
      expect(output).to include("ReviewEngine")
      expect(output).to include("FlowGraph")
      expect(output).to include("Analytics")
      expect(output).to include("SyncInfrastructure")
      expect(output).to include("DesignSystem")
      expect(output).to include("NativeBridge")
      expect(output).to include("Experimental")
    end
  end

  describe "components" do
    it "lists all registered components" do
      output = run_cli("components")
      expect(output).to include("MoveLibrary")
      expect(output).to include("FsrsScheduler")
      expect(output).to include("AuraNetwork")
    end

    it "filters by --kind" do
      output = run_cli("components", "--kind", "service")
      expect(output).to include("FsrsScheduler")
      expect(output).to include("AssetSyncEngine")
      expect(output).not_to include("MoveLibrary")
    end

    it "filters by --cluster" do
      output = run_cli("components", "--cluster", "NativeBridge")
      expect(output).to include("VideoImport")
      expect(output).to include("VisionML")
      expect(output).not_to include("MoveLibrary")
    end
  end

  describe "blast_radius" do
    it "shows affected components for moves_table" do
      output = run_cli("blast_radius", "moves_table")
      expect(output).to include("MoveLibrary")
    end
  end

  describe "trace" do
    it "shows upstream and downstream for a component" do
      # Use the actual registered name
      name = Breakdex::Registry.all.find { |c| c.name.include?("FlashcardReview") }&.name
      output = run_cli("trace", name)
      expect(output).to include("Upstream")
      expect(output).to include("Downstream")
    end
  end

  describe "contracts" do
    it "outputs table format by default" do
      output = run_cli("contracts")
      expect(output).to include("MoveLibrary")
      expect(output).to include("feature")
    end

    it "outputs valid JSON with --format json" do
      output = run_cli("contracts", "--format", "json")
      parsed = JSON.parse(output)
      expect(parsed).to be_an(Array)
      expect(parsed.length).to be > 0
      expect(parsed.first).to have_key("name")
    end

    it "includes full semantic metadata in JSON format" do
      output = run_cli("contracts", "--format", "json")
      parsed = JSON.parse(output)

      # Find the real MoveLibrary (fully qualified name) which has rich semantic data
      move_lib = parsed.find { |c| c["name"] == "Breakdex::Arsenal::MoveLibrary" }
      expect(move_lib).not_to be_nil
      expect(move_lib).to have_key("answers")
      expect(move_lib).to have_key("states")
      expect(move_lib).to have_key("invariants")
      expect(move_lib).to have_key("preferences")
      expect(move_lib).to have_key("purpose")
      expect(move_lib).to have_key("depends_on")
    end

    it "includes Table-specific fields in JSON format" do
      output = run_cli("contracts", "--format", "json")
      parsed = JSON.parse(output)

      # Find MovesTable (exact match via end-of-string) which has columns and concerns
      moves_table = parsed.find { |c| c["name"]&.end_with?("::MovesTable") }
      expect(moves_table).not_to be_nil
      expect(moves_table).to have_key("columns")
      expect(moves_table).to have_key("concerns")
      expect(moves_table["kind"]).to eq("table")
    end

    it "includes Screen-specific fields in JSON format" do
      output = run_cli("contracts", "--format", "json")
      parsed = JSON.parse(output)

      # Find the real MoveListScreen (fully qualified name)
      move_list = parsed.find { |c| c["name"] == "Breakdex::Screens::Tabs::MoveListScreen" }
      expect(move_list).not_to be_nil
      expect(move_list).to have_key("tab")
      expect(move_list).to have_key("interactions")
      expect(move_list).to have_key("view_modes")
    end

    it "includes source_location in JSON format" do
      output = run_cli("contracts", "--format", "json")
      parsed = JSON.parse(output)

      # At least some components should have source_location
      with_source = parsed.select { |c| c.key?("source_location") }
      expect(with_source).not_to be_empty
      loc = with_source.first["source_location"]
      expect(loc).to have_key("file")
      expect(loc).to have_key("line_start")
    end

    it "produces deterministic JSON output with sorted keys" do
      output1 = run_cli("contracts", "--format", "json")
      output2 = run_cli("contracts", "--format", "json")
      expect(output1).to eq(output2)
    end
  end

  describe "graph" do
    it "outputs table format by default" do
      output = run_cli("graph")
      expect(output).to include("->")
      expect(output).to include("depends_on").or include("reads_from").or include("writes_to")
    end

    it "outputs valid JSON with --format json" do
      output = run_cli("graph", "--format", "json")
      parsed = JSON.parse(output)
      expect(parsed).to be_a(Hash)
      expect(parsed).to have_key("edges")
      expect(parsed).to have_key("cycles")
      expect(parsed["edges"]).to be_an(Array)
      expect(parsed["edges"].length).to be > 0
    end

    it "includes from, to, and type for each edge in JSON" do
      output = run_cli("graph", "--format", "json")
      parsed = JSON.parse(output)
      edge = parsed["edges"].first
      expect(edge).to have_key("from")
      expect(edge).to have_key("to")
      expect(edge).to have_key("type")
    end

    it "produces deterministic JSON output" do
      output1 = run_cli("graph", "--format", "json")
      output2 = run_cli("graph", "--format", "json")
      expect(output1).to eq(output2)
    end
  end

  describe "stats" do
    it "outputs table format by default" do
      output = run_cli("stats")
      expect(output).to include("Components:")
      expect(output).to include("Tables:")
      expect(output).to include("Screens:")
      expect(output).to include("Tokens:")
      expect(output).to include("Animations:")
      expect(output).to include("Edges:")
      expect(output).to include("Clusters:")
      expect(output).to include("Cycles:")
    end

    it "outputs valid JSON with --format json" do
      output = run_cli("stats", "--format", "json")
      parsed = JSON.parse(output)
      expect(parsed).to be_a(Hash)
      expect(parsed).to have_key("total_components")
      expect(parsed).to have_key("total_tables")
      expect(parsed).to have_key("total_screens")
      expect(parsed).to have_key("total_tokens")
      expect(parsed).to have_key("total_animations")
      expect(parsed).to have_key("total_edges")
      expect(parsed).to have_key("total_clusters")
      expect(parsed).to have_key("cycles")
      expect(parsed).to have_key("clusters")
      expect(parsed).to have_key("edge_types")
    end

    it "includes cluster breakdown with count and kinds in JSON" do
      output = run_cli("stats", "--format", "json")
      parsed = JSON.parse(output)
      clusters = parsed["clusters"]
      expect(clusters).to be_a(Hash)
      expect(clusters.keys.length).to be > 0

      # Check structure of a cluster entry
      first_cluster = clusters.values.first
      expect(first_cluster).to have_key("count")
      expect(first_cluster).to have_key("kinds")
      expect(first_cluster["kinds"]).to be_an(Array)
    end

    it "includes edge type breakdown in JSON" do
      output = run_cli("stats", "--format", "json")
      parsed = JSON.parse(output)
      edge_types = parsed["edge_types"]
      expect(edge_types).to be_a(Hash)
      expect(edge_types.keys.length).to be > 0
      # At least depends_on should be present
      expect(edge_types).to have_key("depends_on")
    end

    it "produces deterministic JSON output" do
      output1 = run_cli("stats", "--format", "json")
      output2 = run_cli("stats", "--format", "json")
      expect(output1).to eq(output2)
    end
  end
end
