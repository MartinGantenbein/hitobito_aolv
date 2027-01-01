# frozen_string_literal: true

# Copyright (c) 2026-2027, Aargauer OL-Verband. AGPL-3.0-or-later.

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

  it "allows reading household details but not editing them without 2FA" do
    person.update_columns(household_key: "household")
    other.update_columns(household_key: "household",
      additional_information: "Household details")
    private_phone = Fabricate(:phone_number, contactable: other, public: false)
    outsider = Fabricate(:person)
    Group::Team::Member.create!(group: group, person: outsider)
    headers = {Authorization: "Bearer #{token.token}", Accept: "application/json"}

    get "/groups/#{group.id}/people/#{other.id}.json", headers: headers
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Household details")
    expect(response.body).to include(private_phone.number)

    get "/api/people/#{other.id}", params: {include: "phone_numbers"}, headers: headers
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body.dig("data", "attributes", "additional_information")).to eq("Household details")
    expect(body.fetch("included").map { |entry| entry["id"] }).to include(private_phone.id.to_s)

    get "/api/people", headers: headers
    expect(response).to have_http_status(:ok)
    ids = JSON.parse(response.body).fetch("data").map { |entry| entry["id"] }
    expect(ids).to include(other.id.to_s)
    expect(ids).not_to include(outsider.id.to_s)

    put "/api/people/#{other.id}", headers: headers.merge("CONTENT_TYPE" => "application/vnd.api+json"),
      params: {data: {id: other.id.to_s, type: "people",
                     attributes: {first_name: "Changed"}}}.to_json
    expect(response).to have_http_status(:forbidden)
    expect(other.reload.first_name).not_to eq("Changed")
  end
end
