# frozen_string_literal: true

# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe "Administrator and leader permissions" do
  let(:root) { Group::Root.create!(name: "Root") }
  let(:group) { Group::Team.create!(name: "Team", parent: root) }
  let(:person) { Fabricate(:person) }
  let(:other) { Fabricate(:person) }

  before do
    Group::Team::Member.create!(group: group, person: other)
  end

  it "restores administrator write access without requiring activation in the ability" do
    Group::Team::Administrator.create!(group: group, person: person)

    expect(Ability.new(person)).to be_able_to(:update, other)
  end

  it "restores leader read but not write access" do
    Group::Team::Leader.create!(group: group, person: person)

    expect(Ability.new(person)).to be_able_to(:show, other)
    expect(Ability.new(person)).not_to be_able_to(:update, other)
  end

  it "keeps the root-group administrator grant limited to its layer" do
    Group::Root::Administrator.create!(group: root, person: person)

    expect(person.permission?(:layer_full)).to be(true)
    expect(Ability.new(person)).not_to be_able_to(:show, other)
  end
end
