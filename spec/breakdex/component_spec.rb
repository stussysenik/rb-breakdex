# frozen_string_literal: true

require "spec_helper"

RSpec.describe Breakdex::Component do
  before { Breakdex::Registry.reset! }

  let(:component_class) do
    Class.new(described_class) do
      def self.name = "TestComponent"
      def self.kind = :test
    end
  end

  describe "declarative methods" do
    it "stores purpose" do
      component_class.purpose "A test component"
      expect(component_class._purpose).to eq("A test component")
    end

    it "accumulates depends_on symbols" do
      component_class.depends_on :moves_dao, :video_service
      component_class.depends_on :auth_service
      expect(component_class._depends_on).to eq([:moves_dao, :video_service, :auth_service])
    end

    it "accumulates writes_to symbols" do
      component_class.writes_to :moves_table, :reviews_table
      expect(component_class._writes_to).to eq([:moves_table, :reviews_table])
    end

    it "accumulates reads_from symbols" do
      component_class.reads_from :moves_table
      expect(component_class._reads_from).to eq([:moves_table])
    end

    it "accumulates renders_with symbols" do
      component_class.renders_with :move_list_screen, :video_player_widget
      expect(component_class._renders_with).to eq([:move_list_screen, :video_player_widget])
    end

    it "accumulates edited_by symbols" do
      component_class.edited_by :admin_panel
      expect(component_class._edited_by).to eq([:admin_panel])
    end

    it "accumulates configured_by symbols" do
      component_class.configured_by :settings, :env_vars
      expect(component_class._configured_by).to eq([:settings, :env_vars])
    end

    it "accumulates touches symbols" do
      component_class.touches :ios_photos_app
      expect(component_class._touches).to eq([:ios_photos_app])
    end

    it "accumulates breaks_if symbols" do
      component_class.breaks_if :schema_changes, :routing_changes
      expect(component_class._breaks_if).to eq([:schema_changes, :routing_changes])
    end

    it "accumulates validated_by symbols" do
      component_class.validated_by :moves_dao_test
      expect(component_class._validated_by).to eq([:moves_dao_test])
    end

    it "stores routes as strings" do
      component_class.routes "/moves", "/moves/move/:id"
      expect(component_class._routes).to eq(["/moves", "/moves/move/:id"])
    end

    it "stores status symbols" do
      component_class.status :wip, :experimental
      expect(component_class._status).to eq([:wip, :experimental])
    end

    it "stores platform" do
      component_class.platform :ios
      expect(component_class._platform).to eq(:ios)
    end

    it "stores language" do
      component_class.language :swift
      expect(component_class._language).to eq(:swift)
    end

    it "stores file path" do
      component_class.file "ios/Runner/VideoAlbumPlugin.swift"
      expect(component_class._file).to eq("ios/Runner/VideoAlbumPlugin.swift")
    end

    it "accumulates safe_change notes" do
      component_class.safe_change "UI changes are isolated"
      component_class.safe_change "No other screen imports this"
      expect(component_class._safe_changes).to eq(["UI changes are isolated", "No other screen imports this"])
    end

    it "accumulates failure_mode notes" do
      component_class.failure_mode "Null if not initialized"
      expect(component_class._failure_modes).to eq(["Null if not initialized"])
    end
  end

  describe "defaults" do
    it "returns empty arrays for unset collection methods" do
      expect(component_class._depends_on).to eq([])
      expect(component_class._writes_to).to eq([])
      expect(component_class._reads_from).to eq([])
      expect(component_class._breaks_if).to eq([])
      expect(component_class._routes).to eq([])
      expect(component_class._safe_changes).to eq([])
      expect(component_class._failure_modes).to eq([])
    end

    it "returns nil for unset scalar methods" do
      expect(component_class._purpose).to be_nil
      expect(component_class._platform).to be_nil
      expect(component_class._language).to be_nil
      expect(component_class._file).to be_nil
    end
  end

  describe "#contract" do
    it "returns a structured hash of the component's declarations" do
      component_class.purpose "Test"
      component_class.reads_from :moves_table
      component_class.writes_to :reviews_table
      component_class.breaks_if :schema_changes
      component_class.safe_change "Safe to modify display"
      component_class.failure_mode "Crashes on nil"

      contract = component_class.contract
      expect(contract[:name]).to eq("TestComponent")
      expect(contract[:kind]).to eq(:test)
      expect(contract[:reads]).to eq([:moves_table])
      expect(contract[:writes]).to eq([:reviews_table])
      expect(contract[:failure_modes]).to eq(["Crashes on nil"])
      expect(contract[:safe_change_notes]).to eq(["Safe to modify display"])
    end
  end
end
