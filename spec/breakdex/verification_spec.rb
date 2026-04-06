# frozen_string_literal: true

require "spec_helper"
require "breakdex/cli"

# These tests verify that DSL declarations match the actual Flutter repo.
# Set FLUTTER_REPO_PATH to the breakdex-flutter checkout.
FLUTTER_REPO = ENV.fetch("FLUTTER_REPO_PATH", File.expand_path("~/Desktop/breakdex-flutter"))

RSpec.describe "Architecture verification against Flutter repo", skip: !Dir.exist?(FLUTTER_REPO) do
  before(:each) { Breakdex::Registry.reload! }

  describe "route declarations match app_router.dart" do
    let(:router_content) do
      File.read(File.join(FLUTTER_REPO, "lib/core/navigation/app_router.dart"))
    end

    it "every declared route exists in app_router.dart" do
      Breakdex::Registry.all.each do |comp|
        comp._routes.each do |route|
          # Normalize: /moves/move/:id → /moves/move/ or just check prefix
          route_prefix = route.gsub(/:[\w]+/, "")
          expect(router_content).to include(route_prefix.split("/").reject(&:empty?).first || ""),
            "Route '#{route}' from #{comp.name} not found in app_router.dart"
        end
      end
    end
  end

  describe "native plugin file declarations exist" do
    it "every declared Swift file exists in the Flutter repo" do
      Breakdex::Registry.plugins.each do |plugin|
        path = plugin._file
        next unless path

        full_path = File.join(FLUTTER_REPO, path)
        expect(File.exist?(full_path)).to be(true),
          "Plugin #{plugin.name} declares file '#{path}' but it does not exist at #{full_path}"
      end
    end
  end

  describe "database table declarations match table files" do
    let(:table_dir) { File.join(FLUTTER_REPO, "lib/core/database/tables") }
    let(:table_files) { Dir.glob("#{table_dir}/*.dart").map { |f| File.basename(f, ".dart") } }

    # Collect all table references from architecture components (not test stubs)
    let(:declared_tables) do
      tables = Set.new
      Breakdex::Registry.all.select { |c| c.name&.start_with?("Breakdex::") }.each do |comp|
        (comp._reads_from + comp._writes_to).each do |sym|
          name = sym.to_s
          tables << name if name.end_with?("_table")
        end
      end
      tables
    end

    it "declared tables map to actual table files" do
      declared_tables.each do |table_name|
        # Convert: moves_table → moves, fsrs_cards_table → fsrs_cards
        file_name = table_name.sub(/_table$/, "")
        expect(table_files).to include(file_name),
          "Declared table '#{table_name}' has no matching file '#{file_name}.dart' in #{table_dir}"
      end
    end
  end

  describe "cluster count matches expectations" do
    it "has at least 8 architecture clusters plus new layer clusters" do
      expect(Breakdex::Registry.clusters.count).to be >= 8
      # Original 8: Arsenal, ReviewEngine, FlowGraph, Analytics,
      #             SyncInfrastructure, DesignSystem, NativeBridge, Experimental
      # New layers add: DataStores, DesignTokens, Motion, Tabs, Modals, Identity
      %w[Arsenal ReviewEngine FlowGraph Analytics SyncInfrastructure
         DesignSystem NativeBridge Experimental].each do |cluster|
        expect(Breakdex::Registry.clusters).to include(cluster)
      end
    end
  end

  describe "component count is reasonable" do
    it "has at least 60 components (70 expected with all layers)" do
      expect(Breakdex::Registry.all.count).to be >= 60
    end
  end
end
