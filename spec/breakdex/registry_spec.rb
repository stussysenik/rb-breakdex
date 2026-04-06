# frozen_string_literal: true

require "spec_helper"

RSpec.describe Breakdex::Registry do
  before { described_class.reset! }

  describe ".register" do
    it "stores a component by name" do
      component = double("component", name: "TestComponent", kind: :feature, cluster: nil)
      described_class.register(component)
      expect(described_class.find("TestComponent")).to eq(component)
    end
  end

  describe ".find" do
    it "returns nil for unknown components" do
      expect(described_class.find("Nonexistent")).to be_nil
    end
  end

  describe ".all" do
    it "returns all registered components" do
      c1 = double("c1", name: "A", kind: :feature, cluster: nil)
      c2 = double("c2", name: "B", kind: :service, cluster: nil)
      described_class.register(c1)
      described_class.register(c2)
      expect(described_class.all).to contain_exactly(c1, c2)
    end
  end

  describe ".features" do
    it "returns only feature-kind components" do
      feat = double("feat", name: "F1", kind: :feature, cluster: nil)
      svc = double("svc", name: "S1", kind: :service, cluster: nil)
      described_class.register(feat)
      described_class.register(svc)
      expect(described_class.features).to eq([feat])
    end
  end

  describe ".services" do
    it "returns only service-kind components" do
      svc = double("svc", name: "S1", kind: :service, cluster: nil)
      described_class.register(svc)
      expect(described_class.services).to eq([svc])
    end
  end

  describe ".plugins" do
    it "returns only plugin-kind components" do
      plug = double("plug", name: "P1", kind: :plugin, cluster: nil)
      described_class.register(plug)
      expect(described_class.plugins).to eq([plug])
    end
  end

  describe ".clusters" do
    it "returns unique cluster names from registered components" do
      c1 = double("c1", name: "A", kind: :feature, cluster: "Arsenal")
      c2 = double("c2", name: "B", kind: :feature, cluster: "Arsenal")
      c3 = double("c3", name: "C", kind: :service, cluster: "ReviewEngine")
      described_class.register(c1)
      described_class.register(c2)
      described_class.register(c3)
      expect(described_class.clusters).to contain_exactly("Arsenal", "ReviewEngine")
    end

    it "excludes nil clusters" do
      c1 = double("c1", name: "A", kind: :feature, cluster: nil)
      described_class.register(c1)
      expect(described_class.clusters).to be_empty
    end
  end

  describe ".depending_on" do
    it "returns components whose depends_on includes the target" do
      c1 = double("c1", name: "A", kind: :feature, cluster: nil,
                   _depends_on: [:moves_dao, :video_service])
      c2 = double("c2", name: "B", kind: :feature, cluster: nil,
                   _depends_on: [:moves_dao])
      c3 = double("c3", name: "C", kind: :service, cluster: nil,
                   _depends_on: [:auth_service])
      described_class.register(c1)
      described_class.register(c2)
      described_class.register(c3)
      expect(described_class.depending_on(:moves_dao)).to contain_exactly(c1, c2)
    end
  end

  describe ".reset!" do
    it "clears all registered components" do
      described_class.register(double("c", name: "X", kind: :feature, cluster: nil))
      described_class.reset!
      expect(described_class.all).to be_empty
    end
  end
end
