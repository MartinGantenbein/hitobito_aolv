# frozen_string_literal: true

# Copyright (c) 2027, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe "Household profiles", type: :request do
  let(:root) { Group::Root.create!(name: "Root") }
  let(:group) { Group::Team.create!(name: "Team", parent: root) }
  let(:other_group) { Group::Team.create!(name: "Other team", parent: root) }
  let(:person) { Fabricate(:person, household_key: "household") }
  let(:housemate) do
    Fabricate(:person, household_key: "household", additional_information: "Household details")
  end

  before do
    Group::Team::Member.create!(group: group, person: person)
    Group::Team::Member.create!(group: other_group, person: housemate)
    sign_in(person)
  end

  it "links to a household member's readable profile without allowing editing" do
    get "/groups/#{group.id}/people/#{person.id}"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(housemate.full_name)
    expect(response.body).to include("/people/#{housemate.id}")

    get "/people/#{housemate.id}"
    expect(response).to redirect_to(group_person_path(other_group, housemate))
    follow_redirect!
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Household details")

    expect { get "/groups/#{other_group.id}/people/#{housemate.id}/edit" }
      .to raise_error(CanCan::AccessDenied)
  end
end
