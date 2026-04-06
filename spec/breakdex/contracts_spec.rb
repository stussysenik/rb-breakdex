# frozen_string_literal: true

require "spec_helper"
require "json"

RSpec.describe "Contract Registry" do
  before { Breakdex::Registry.reset! }

  def define_feature(name, **opts)
    Class.new(Breakdex::Feature) do
      define_singleton_method(:name) { name }
      purpose opts[:purpose] || "test"
      reads_from(*opts[:reads_from])   if opts[:reads_from]
      writes_to(*opts[:writes_to])     if opts[:writes_to]
      breaks_if(*opts[:breaks_if])     if opts[:breaks_if]
      safe_change(opts[:safe_change])  if opts[:safe_change]
      failure_mode(opts[:failure_mode]) if opts[:failure_mode]
    end
  end

  describe "Registry.contracts_reading" do
    it "finds all components that read from a target" do
      define_feature("MoveList", reads_from: [:moves_table])
      define_feature("Stats", reads_from: [:moves_table, :reviews_table])
      define_feature("Auth", reads_from: [:auth_table])

      result = Breakdex::Registry.contracts_reading(:moves_table)
      names = result.map(&:name)
      expect(names).to contain_exactly("MoveList", "Stats")
    end
  end

  describe "Registry.contracts_writing" do
    it "finds all components that write to a target" do
      define_feature("ReviewScreen", writes_to: [:reviews_table])
      define_feature("SyncEngine", writes_to: [:reviews_table, :moves_table])
      define_feature("Stats", reads_from: [:reviews_table])

      result = Breakdex::Registry.contracts_writing(:reviews_table)
      names = result.map(&:name)
      expect(names).to contain_exactly("ReviewScreen", "SyncEngine")
    end
  end

  describe "Registry.export_contracts" do
    it "returns a JSON-serializable array of contract hashes" do
      define_feature("MoveList",
        reads_from: [:moves_table],
        writes_to: [:moves_table],
        safe_change: "UI layout safe",
        failure_mode: "Empty state on DB failure")

      contracts = Breakdex::Registry.export_contracts
      expect(contracts).to be_an(Array)
      expect(contracts.length).to eq(1)

      c = contracts.first
      expect(c[:name]).to eq("MoveList")
      expect(c[:kind]).to eq(:feature)
      expect(c[:reads]).to eq([:moves_table])
      expect(c[:writes]).to eq([:moves_table])
      expect(c[:safe_change_notes]).to eq(["UI layout safe"])
      expect(c[:failure_modes]).to eq(["Empty state on DB failure"])

      # Must be JSON-serializable
      expect { JSON.generate(contracts) }.not_to raise_error
    end
  end
end
