# frozen_string_literal: true

# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe "Member permissions with two-factor authentication" do
  let(:root) { Group::Root.create!(name: "Root") }
  let(:group) { Group::Team.create!(name: "Team", parent: root) }
  let(:person) { Fabricate(:person) }
  let(:other) { Fabricate(:person) }
  let(:authenticator) do
    Authenticatable::TwoFactors::Totp.new(person,
      {pending_totp_secret: People::OneTimePassword.generate_secret})
  end

  before do
    role_type.create!(group: group, person: person)
    Group::Team::Member.create!(group: group, person: other)
  end

  shared_examples "an optional two-factor member" do
    it "retains self-service without access to the group member list" do
      expect(Ability.new(person)).to be_able_to(:update, person)
      expect(Ability.new(person)).not_to be_able_to(:index_people, group)
      expect(person.permission?(:group_read)).to be(false)
      expect(Person.accessible_by(PersonReadables.new(person))).not_to include(other)
    end

    it "grants group read when two-factor authentication is registered" do
      authenticator.register!
      person.reload

      expect(Ability.new(person)).to be_able_to(:index_people, group)
      expect(person.permission?(:group_read)).to be(true)
      expect(Person.accessible_by(PersonReadables.new(person))).to include(other)
    end

    it "removes group read when two-factor authentication is disabled" do
      authenticator.register!
      expect(Ability.new(person)).to be_able_to(:index_people, group)
      authenticator.disable!

      expect(Ability.new(Person.find(person.id))).not_to be_able_to(:index_people, group)
      expect(person.permission?(:group_read)).to be(false)
    end

    it "removes group read when the registered secret is reset" do
      authenticator.register!
      expect(Ability.new(person)).to be_able_to(:index_people, group)
      authenticator.reset!

      expect(Ability.new(Person.find(person.id))).not_to be_able_to(:index_people, group)
      expect(person.permission?(:group_read)).to be(false)
    end

    it "does not grant group read when TOTP is disabled but a secret remains" do
      authenticator.register!
      person.update!(two_factor_authentication: nil)

      expect(person.permission?(:group_read)).to be(false)
    end

    it "does not extend group read to another group in the same layer" do
      subgroup = Group::Grouping.create!(name: "Subgroup", parent: group)
      outsider = Fabricate(:person)
      Group::Grouping::Member.create!(group: subgroup, person: outsider)
      authenticator.register!

      expect(Ability.new(person)).not_to be_able_to(:show, outsider)
      expect(Person.accessible_by(PersonReadables.new(person))).not_to include(outsider)
    end

    it "reports activation-dependent role grants to OAuth clients" do
      role = person.roles.first
      expect(role.decorate.for_oauth[:permissions]).not_to include(:group_read)

      authenticator.register!
      expect(person.reload.roles.first.decorate.for_oauth[:permissions]).to include(:group_read)
      expect(role_type.permissions).to include(:group_read)
    end
  end

  context "with a member role" do
    let(:role_type) { Group::Team::Member }

    it_behaves_like "an optional two-factor member"

    it "preserves permissions from other roles without two-factor authentication" do
      Group::Team::Treasurer.create!(group: group, person: person)

      expect(person.reload.permission?(:finance)).to be(true)
      expect(Ability.new(person)).not_to be_able_to(:index_people, group)
    end

    it "preserves service-token permission checks" do
      token_user = ServiceToken.new(layer: group, permission: "layer_read").dynamic_user

      expect(token_user.permission?(:layer_read)).to be(false)
      expect(token_user.groups_with_permission(:layer_read)).to include(group)
    end

    it "evaluates multiple roles without loading their owner once per role" do
      subgroup = Group::Grouping.create!(name: "Subgroup", parent: group)
      Group::Grouping::Member.create!(group: subgroup, person: person)
      authenticator.register!
      person.reload

      queries = QueryHelpers.count_queries do
        expect(Ability.new(person)).to be_able_to(:index_people, group)
        expect(person.decorate.roles_for_oauth.flat_map { |role| role[:permissions] })
          .to include(:group_read)
      end

      expect(queries.count_per_query["Person Load"]).to eq(1)
    end

    it "loads no extra owners for scoped roles of the same person" do
      subgroup = Group::Grouping.create!(name: "Subgroup", parent: group)
      Group::Grouping::Member.create!(group: subgroup, person: person)
      person.reload

      queries = QueryHelpers.count_queries { person.roles.active.flat_map(&:permissions) }

      expect(queries.count_per_query["Person Load"]).to eq(0)
    end

    it "raises when the person has only selected public attributes" do
      partial_person = Person.only_public_data.find(person.id)

      expect { partial_person.member_two_factor_active? }
        .to raise_error(ActiveModel::MissingAttributeError)
    end

    it "raises when the authentication method was not selected" do
      partial_person = Person.select(:id, :encrypted_two_fa_secret).find(person.id)

      expect { partial_person.member_two_factor_active? }
        .to raise_error(ActiveModel::MissingAttributeError)
    end

    it "raises when the registered secret was not selected, even if 2FA is disabled" do
      partial_person = Person.select(:id, :two_factor_authentication).find(person.id)

      expect { partial_person.member_two_factor_active? }
        .to raise_error(ActiveModel::MissingAttributeError)
    end
  end

  context "with an external member role" do
    let(:role_type) { Group::Team::ExternalMember }

    it_behaves_like "an optional two-factor member"
  end
end
