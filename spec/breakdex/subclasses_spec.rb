# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Component subclasses" do
  before { Breakdex::Registry.reset! }

  describe Breakdex::Feature do
    it "has kind :feature" do
      expect(described_class.kind).to eq(:feature)
    end
  end

  describe Breakdex::Service do
    it "has kind :service" do
      expect(described_class.kind).to eq(:service)
    end
  end

  describe Breakdex::Plugin do
    it "has kind :plugin" do
      expect(described_class.kind).to eq(:plugin)
    end
  end

  describe Breakdex::Theme do
    it "has kind :theme" do
      expect(described_class.kind).to eq(:theme)
    end
  end

  describe Breakdex::System do
    it "has kind :system" do
      expect(described_class.kind).to eq(:system)
    end
  end

  describe "auto-registration" do
    it "registers a Feature subclass in the Registry" do
      klass = Class.new(Breakdex::Feature) do
        def self.name = "TestFeature"
        purpose "A test feature"
      end
      expect(Breakdex::Registry.find("TestFeature")).to eq(klass)
      expect(Breakdex::Registry.features).to include(klass)
    end

    it "registers a Service subclass in the Registry" do
      klass = Class.new(Breakdex::Service) do
        def self.name = "TestService"
        purpose "A test service"
      end
      expect(Breakdex::Registry.find("TestService")).to eq(klass)
      expect(Breakdex::Registry.services).to include(klass)
    end

    it "does not register the base types themselves" do
      expect(Breakdex::Registry.find("Breakdex::Feature")).to be_nil
    end
  end

  describe "cluster detection via module nesting" do
    it "detects cluster from module namespace" do
      # Simulate: module Arsenal; class MoveLibrary < Feature; end; end
      mod = Module.new do
        def self.name = "Arsenal"
      end
      klass = Class.new(Breakdex::Feature) do
        def self.name = "Arsenal::MoveLibrary"
        purpose "Move CRUD"
      end
      # The class name includes the module path, so cluster should be "Arsenal"
      expect(klass.cluster).to eq("Arsenal")
      expect(Breakdex::Registry.clusters).to include("Arsenal")
    end

    it "returns nil cluster for top-level classes" do
      klass = Class.new(Breakdex::Feature) do
        def self.name = "TopLevel"
      end
      expect(klass.cluster).to be_nil
    end
  end
end
