# frozen_string_literal: true

# Copyright (c) 2026-2027, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe Export::PeopleExportJob do
  let(:root) { Group::Root.create!(name: "Root") }
  let(:group) { Group::Team.create!(name: "Team", parent: root) }
  let(:person) { Fabricate(:person) }
  let(:other) { Fabricate(:person) }
  let(:authenticator) do
    Authenticatable::TwoFactors::Totp.new(person,
      {pending_totp_secret: People::OneTimePassword.generate_secret})
  end

  before do
    Group::Team::Member.create!(group: group, person: person)
    Group::Team::Member.create!(group: group, person: other)
    allow(Role).to receive(:all_types).and_return([Group::Team::Member])
  end

  it "uses permissions at execution rather than when the export was created" do
    authenticator.register!
    enabled_job = described_class.new(:csv, person.id, group.id, {}, {})
    expect(enabled_job.send(:data)).to include(other.last_name)

    job = described_class.new(:csv, person.id, group.id, {}, {})
    authenticator.disable!

    expect(job.send(:data)).not_to include(other.last_name)
  end

  it "limits exports without 2FA to household members and existing permissions" do
    person.update_columns(household_key: "household")
    other.update_columns(household_key: "household", last_name: "HouseholdExportPerson")
    outsider = Fabricate(:person, last_name: "UnrelatedExportPerson")
    Group::Team::Member.create!(group: group, person: outsider)
    job = described_class.new(:csv, person.id, group.id, {}, {full: true})

    data = job.send(:data)
    expect(data).to include(other.last_name)
    expect(data).not_to include(outsider.last_name)
    expect(job.send(:full?)).to be(false)
  end
end
