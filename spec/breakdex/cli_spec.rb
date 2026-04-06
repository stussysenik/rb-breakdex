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
  end
end
