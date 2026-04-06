# frozen_string_literal: true

require "spec_helper"

RSpec.describe Breakdex::Graph do
  before { Breakdex::Registry.reset! }

  # Helper to define a quick component
  def define_feature(name, **opts)
    Class.new(Breakdex::Feature) do
      define_singleton_method(:name) { name }
      purpose opts[:purpose] || "test"
      depends_on(*opts[:depends_on])    if opts[:depends_on]
      reads_from(*opts[:reads_from])    if opts[:reads_from]
      writes_to(*opts[:writes_to])      if opts[:writes_to]
      configured_by(*opts[:configured_by]) if opts[:configured_by]
      breaks_if(*opts[:breaks_if])      if opts[:breaks_if]
      routes(*opts[:routes])            if opts[:routes]
    end
  end

  def define_service(name, **opts)
    Class.new(Breakdex::Service) do
      define_singleton_method(:name) { name }
      purpose opts[:purpose] || "test"
      depends_on(*opts[:depends_on])    if opts[:depends_on]
      reads_from(*opts[:reads_from])    if opts[:reads_from]
      writes_to(*opts[:writes_to])      if opts[:writes_to]
      breaks_if(*opts[:breaks_if])      if opts[:breaks_if]
    end
  end

  describe "#edges" do
    it "creates typed edges from declarations" do
      define_feature("A", depends_on: [:b_service], reads_from: [:data_table])
      graph = described_class.new

      edges = graph.edges
      expect(edges).to include(have_attributes(from: "A", to: "b_service", type: :depends_on))
      expect(edges).to include(have_attributes(from: "A", to: "data_table", type: :reads_from))
    end
  end

  describe "#upstream" do
    it "returns direct dependencies" do
      define_service("AuthService", purpose: "auth")
      define_feature("LoginScreen", depends_on: [:AuthService])

      graph = described_class.new
      expect(graph.upstream("LoginScreen")).to include("AuthService")
    end

    it "returns transitive dependencies" do
      define_service("FsrsLib", purpose: "fsrs algorithm")
      define_service("FsrsScheduler", depends_on: [:FsrsLib])
      define_feature("FlashcardReview", depends_on: [:FsrsScheduler])

      graph = described_class.new
      result = graph.upstream("FlashcardReview")
      expect(result).to include("FsrsScheduler", "FsrsLib")
    end

    it "follows reads_from and configured_by edges" do
      define_feature("StatsScreen", reads_from: [:reviews_table], configured_by: [:stats_config])

      graph = described_class.new
      result = graph.upstream("StatsScreen")
      expect(result).to include("reviews_table", "stats_config")
    end
  end

  describe "#downstream" do
    it "returns components that depend on the target" do
      define_service("MovesDao", purpose: "data access")
      define_feature("MoveList", depends_on: [:MovesDao])
      define_feature("FlashcardReview", depends_on: [:MovesDao])

      graph = described_class.new
      result = graph.downstream("MovesDao")
      expect(result).to include("MoveList", "FlashcardReview")
    end

    it "returns transitive downstream" do
      define_service("MovesDao", purpose: "data access")
      define_feature("MoveList", depends_on: [:MovesDao])
      define_feature("SearchWidget", depends_on: [:MoveList])

      graph = described_class.new
      result = graph.downstream("MovesDao")
      expect(result).to include("MoveList", "SearchWidget")
    end
  end

  describe "#blast_radius" do
    it "ranks breaks_if declarations higher than transitive discoveries" do
      define_feature("MoveList",
        reads_from: [:moves_table],
        breaks_if: [:moves_table_schema_changes])
      define_feature("Stats",
        reads_from: [:moves_table])

      graph = described_class.new
      result = graph.blast_radius("moves_table")

      # MoveList has explicit breaks_if, should appear before Stats
      names = result.map { |r| r[:name] }
      expect(names).to include("MoveList", "Stats")
      expect(names.index("MoveList")).to be < names.index("Stats")
    end

    it "includes components with routes when targeting router" do
      define_feature("MoveList", routes: ["/moves"])
      define_feature("DrillScreen", routes: ["/drill"])

      graph = described_class.new
      result = graph.blast_radius("app_router")
      names = result.map { |r| r[:name] }
      expect(names).to include("MoveList", "DrillScreen")
    end
  end

  describe "#cycles" do
    it "returns empty array when no cycles exist" do
      define_service("A", purpose: "a")
      define_feature("B", depends_on: [:A])

      graph = described_class.new
      expect(graph.cycles).to be_empty
    end

    it "detects circular dependencies" do
      # Create a cycle: X depends on Y, Y depends on X
      define_service("X", depends_on: [:Y])
      define_service("Y", depends_on: [:X])

      graph = described_class.new
      expect(graph.cycles).not_to be_empty
    end
  end
end
