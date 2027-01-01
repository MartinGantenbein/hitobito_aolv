# frozen_string_literal: true

# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe "roles/_person_fields.html.haml" do
  let(:group) { groups(:top_group) }
  let(:role) { Role.new(group: group, person: Person.new) }
  let(:form_builder) { StandardFormBuilder.new(:role, role, view, {builder: StandardFormBuilder}) }
  let(:policy_finder) { Group::PrivacyPolicyFinder.for(group: group) }

  before do
    assign(:policy_finder, policy_finder)
    allow(view).to receive(:entry).and_return(role)
    allow(view).to receive(:can?).and_return(true)
  end

  it "renders each AOLV field once when creating a person with a role" do
    render partial: "roles/person_fields", locals: {f: form_builder}

    expect(rendered).to have_selector('input[name="role[new_person][title]"]', count: 1,
      visible: :all)
    expect(rendered).to have_selector('input[name="role[new_person][sicard]"]', count: 1,
      visible: :all)
    expect(rendered).to have_selector('input[name="role[new_person][iban]"]', count: 1,
      visible: :all)
  end

  it "keeps the AOLV fields between email and privacy-policy acceptance" do
    allow(policy_finder).to receive(:acceptance_needed?).and_return(true)

    render partial: "roles/person_fields", locals: {f: form_builder}

    fields = Nokogiri::HTML.fragment(rendered).css('input:not([type="hidden"])')
    expect(fields.map { |field| field["name"] }).to end_with(
      "role[new_person][email]", "role[new_person][title]", "role[new_person][sicard]",
      "role[new_person][iban]", "role[new_person][privacy_policy_accepted]"
    )
  end
end
