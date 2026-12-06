# frozen_string_literal: true

require "spec_helper"

describe "roles/_person_fields.html.haml" do
  let(:group) { groups(:top_group) }
  let(:role) { Role.new(group: group, person: Person.new) }
  let(:form_builder) { StandardFormBuilder.new(:role, role, view, {builder: StandardFormBuilder}) }

  before do
    assign(:policy_finder, Group::PrivacyPolicyFinder.for(group: group))
    allow(view).to receive(:entry).and_return(role)
    allow(view).to receive(:can?).and_return(true)
  end

  it "renders custom title, sicard and iban fields for new person" do
    render partial: "roles/person_fields", locals: {f: form_builder}

    expect(rendered).to have_selector('input[name="role[new_person][title]"]', visible: :all)
    expect(rendered).to have_selector('input[name="role[new_person][sicard]"]', visible: :all)
    expect(rendered).to have_selector('input[name="role[new_person][iban]"]', visible: :all)
  end
end
