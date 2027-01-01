# frozen_string_literal: true

# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe "Member permissions over OAuth", type: :request do
  let(:root) { Group::Root.create!(name: "Root") }
  let(:group) { Group::Team.create!(name: "Team", parent: root) }
  let(:person) { Fabricate(:person) }
  let(:other) { Fabricate(:person) }
  let(:application) { Fabricate(:application) }
  let(:token) do
    Fabricate(:access_token, application: application,
      scopes: "people with_roles", resource_owner_id: person.id)
  end
  let(:authenticator) do
    Authenticatable::TwoFactors::Totp.new(person,
      {pending_totp_secret: People::OneTimePassword.generate_secret})
  end

  before do
    Group::Team::Member.create!(group: group, person: person)
    Group::Team::Member.create!(group: group, person: other)
  end

  it "applies current activation to API access and role claims of an existing token" do
    headers = {Authorization: "Bearer #{token.token}", Accept: "application/json"}
    get "/groups/#{group.id}/people/#{other.id}", headers: headers
    expect(response).to have_http_status(:forbidden)

    get "/oauth/profile", headers: headers.merge("X-Scope" => "with_roles")
    expect(response.parsed_body.fetch("roles").first.fetch("permissions")).not_to include("group_read")

    authenticator.register!
    get "/groups/#{group.id}/people/#{other.id}", headers: headers
    expect(response).to have_http_status(:ok)

    get "/oauth/profile", headers: headers.merge("X-Scope" => "with_roles")
    expect(response.parsed_body.fetch("roles").first.fetch("permissions")).to include("group_read")

    authenticator.disable!
    get "/groups/#{group.id}/people/#{other.id}", headers: headers
    expect(response).to have_http_status(:forbidden)
  end
end
