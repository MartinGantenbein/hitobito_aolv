# frozen_string_literal: true

# Copyright (c) 2027, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe "Household read permission" do
  let(:root) { Group::Root.create!(name: "Root") }
  let(:group) { Group::Team.create!(name: "Team", parent: root) }
  let(:other_group) { Group::Team.create!(name: "Other team", parent: root) }
  let(:person) { Fabricate(:person, household_key: "household") }
  let(:housemate) { Fabricate(:person, household_key: "household") }
  let(:outsider) { Fabricate(:person, household_key: "other") }
  let(:ability) { Ability.new(person) }

  before do
    role_type.create!(group: group, person: person)
    Group::Team::Member.create!(group: other_group, person: housemate)
    Group::Team::Member.create!(group: group, person: outsider)
  end

  shared_examples "a household reader" do
    it "grants the same read-level profile abilities as group read without 2FA" do
      expect(person.permission?(:household_read)).to be(true)
      expect(person.permission?(:group_read)).to be(false)
      expect(ability).to be_able_to(:show, housemate)
      expect(ability).to be_able_to(:show_details, housemate)
      expect(ability).to be_able_to(:index_messages, housemate)
      expect(ability).not_to be_able_to(:show_full, housemate)
      expect(ability).not_to be_able_to(:update, housemate)
      expect(ability).not_to be_able_to(:update_email, housemate)
      expect(ability).not_to be_able_to(:create_households, Person)
      expect(ability).not_to be_able_to(:show, outsider)
    end

    it "includes household members in person and detail scopes, but not full access" do
      expect(Person.accessible_by(PersonReadables.new(person))).to include(housemate)
      expect(Person.accessible_by(PersonDetailsReadables.new(person))).to include(housemate)
      expect(Person.accessible_by(PersonFullReadables.new(person))).not_to include(housemate)
      expect(Person.accessible_by(PersonReadables.new(person))).not_to include(outsider)
    end

    it "restricts group-scoped results to household members in that group" do
      expect(Person.accessible_by(PersonReadables.new(person, other_group))).to include(housemate)
      expect(Person.accessible_by(PersonReadables.new(person, group))).not_to include(outsider)
    end

    it "does not consider blank household keys a shared household" do
      [nil, ""].each do |key|
        person.update_columns(household_key: key)
        housemate.update_columns(household_key: key)
        person.reload
        housemate.reload

        expect(Ability.new(person)).not_to be_able_to(:show, housemate)
        expect(Person.accessible_by(PersonReadables.new(person))).not_to include(housemate)
      end
    end

    it "reports household read in OAuth role claims without granting group read" do
      permissions = person.roles.first.decorate.for_oauth[:permissions]
      expect(permissions).to include(:household_read)
      expect(permissions).not_to include(:group_read)
    end
  end

  context "with a member role" do
    let(:role_type) { Group::Team::Member }

    it_behaves_like "a household reader"

    it "preserves household access when group read is enabled, even for a roleless housemate" do
      housemate.roles.destroy_all
      authenticator = Authenticatable::TwoFactors::Totp.new(person,
        {pending_totp_secret: People::OneTimePassword.generate_secret})
      authenticator.register!
      person.reload

      expect(Ability.new(person)).to be_able_to(:show, housemate)
      expect(Person.accessible_by(PersonReadables.new(person))).to include(housemate)
      expect(Person.accessible_by(PersonReadables.new(person))).to include(outsider)
      expect(Person.accessible_by(PersonReadables.new(person, group))).to include(outsider)
    end

    it "revokes household access when the household changes" do
      expect(ability).to be_able_to(:show, housemate)
      housemate.update_columns(household_key: "different")

      expect(Ability.new(person)).not_to be_able_to(:show, housemate.reload)
      expect(Person.accessible_by(PersonReadables.new(person))).not_to include(housemate)
    end

    it "preserves access to ended roles when requested for a readable group" do
      allow(Settings.people).to receive(:ended_roles_readable_for).and_return(nil)
      role = outsider.roles.first
      role.update!(start_on: 2.days.ago.to_date, end_on: 1.day.ago.to_date)
      authenticator = Authenticatable::TwoFactors::Totp.new(person,
        {pending_totp_secret: People::OneTimePassword.generate_secret})
      authenticator.register!
      person.reload

      expect(Person.accessible_by(PersonReadables.new(person, group, include_ended_roles: true)))
        .to include(outsider)
    end

    it "does not expose other group memberships through access in a readable group" do
      Group::Team::Member.create!(group: other_group, person: outsider)
      authenticator = Authenticatable::TwoFactors::Totp.new(person,
        {pending_totp_secret: People::OneTimePassword.generate_secret})
      authenticator.register!
      person.reload

      expect(Person.accessible_by(PersonReadables.new(person))).to include(outsider)
      expect(Person.accessible_by(PersonReadables.new(person, other_group))).not_to include(outsider)
      expect(Person.accessible_by(PersonReadables.new(person, other_group))).to include(housemate)
    end

    it "preserves contact visibility without exposing details" do
      Group::Team::Member.create!(group: other_group, person: outsider)
      person.update!(contact_data_visible: true)
      outsider.update!(contact_data_visible: true)

      expect(Person.accessible_by(PersonReadables.new(person, other_group)))
        .to include(housemate, outsider)
      expect(Person.accessible_by(PersonDetailsReadables.new(person, other_group)))
        .to include(housemate)
      expect(Person.accessible_by(PersonDetailsReadables.new(person, other_group)))
        .not_to include(outsider)
    end

    it "checks partially selected people without a query for each household member" do
      other_housemate = Fabricate(:person, household_key: "household")
      partial_people = Person.only_public_data.where(id: [housemate.id, other_housemate.id]).to_a
      ability
      queries = QueryHelpers.count_queries do
        partial_people.each { |entry| expect(ability).to be_able_to(:show_details, entry) }
      end

      expect(queries.count_per_query["Person Pluck"]).to eq(1)
    end
  end

  context "with an external member role" do
    let(:role_type) { Group::Team::ExternalMember }

    it_behaves_like "a household reader"
  end

  context "without a member role" do
    let(:role_type) { Group::Team::Treasurer }

    it "does not grant household access" do
      expect(ability).not_to be_able_to(:show, housemate)
      expect(Person.accessible_by(PersonReadables.new(person))).not_to include(housemate)
    end
  end
end
