# frozen_string_literal: true

# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe "people/_fields.html.haml" do
  let(:person) { people(:bottom_member) }

  before do
    allow(view).to receive(:entry).and_return(PersonDecorator.decorate(person))
    allow(view).to receive(:f).and_return(
      StandardFormBuilder.new(:person, person, view, {builder: StandardFormBuilder})
    )
    allow(controller).to receive(:current_user).and_return(person)
    allow(view).to receive(:current_user).and_return(person)
  end

  it "renders each AOLV field once at the end of the name fieldset" do
    render

    expect(rendered).to have_selector('input[name="person[title]"]', count: 1)
    expect(rendered).to have_selector('input[name="person[sicard]"]', count: 1)
    expect(rendered).to have_selector('input[name="person[iban]"]', count: 1)

    fields = Nokogiri::HTML.fragment(rendered).at_css("fieldset").css("input")
    expect(fields.map { |field| field["name"] }).to end_with(
      "person[title]", "person[sicard]", "person[iban]"
    )
  end
end
