# frozen_string_literal: true

# Copyright (c) 2026-2027, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe Devise::Hitobito::SessionsController do
  let(:root) { Group::Root.create!(name: "Root") }
  let(:group) { Group::Team.create!(name: "Team", parent: root) }
  let(:password) { "a-secure-test-password" }
  let(:person) { Fabricate(:person, password: password) }

  before do
    request.env["devise.mapping"] = Devise.mappings[:person]
    allow(Settings).to receive(:auth).and_return(double(skip_2fa: false))
    role_type.create!(group: role_group, person: person)
  end

  shared_examples "a role requiring two-factor enrollment" do
    it "starts two-factor enrollment after password authentication" do
      post :create, params: {person: {login_identity: person.email, password: password}}

      expect(response).to redirect_to(new_users_second_factor_path)
      expect(session[:pending_two_factor_person_id]).to eq(person.id)
      expect(session[:pending_second_factor_authentication]).to eq("totp")
      expect(session["warden.user.person.key"]).to be_nil
    end
  end

  context "as a team administrator" do
    let(:role_type) { Group::Team::Administrator }
    let(:role_group) { group }

    it_behaves_like "a role requiring two-factor enrollment"
  end

  context "as a team leader" do
    let(:role_type) { Group::Team::Leader }
    let(:role_group) { group }

    it_behaves_like "a role requiring two-factor enrollment"
  end

  context "as a team treasurer" do
    let(:role_type) { Group::Team::Treasurer }
    let(:role_group) { group }

    it_behaves_like "a role requiring two-factor enrollment"
  end

  context "as a club treasurer" do
    let(:role_type) { Group::Club::Treasurer }
    let(:role_group) { Group::Club.create!(name: "Club", parent: root) }

    it_behaves_like "a role requiring two-factor enrollment"
  end

  context "as a root-group administrator" do
    let(:role_type) { Group::Root::Administrator }
    let(:role_group) { root }

    it_behaves_like "a role requiring two-factor enrollment"
  end

  context "as a member" do
    let(:role_type) { Group::Team::Member }
    let(:role_group) { group }

    it "allows password login without two-factor enrollment" do
      post :create, params: {person: {login_identity: person.email, password: password}}

      expect(controller.send(:current_person)).to eq(person)
      expect(session[:pending_two_factor_person_id]).to be_nil
    end
  end
end
