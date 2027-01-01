# frozen_string_literal: true

# Copyright (c) 2027, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe "managed-person access" do
  it "enables relationship management and its API without self-service creation" do
    expect(FeatureGate.enabled?("people.people_managers")).to be(true)
    expect(FeatureGate.enabled?("people.people_managers.api")).to be(true)
    expect(FeatureGate.enabled?("people.people_managers.self_service_managed_creation")).to be(false)
  end
end
