# frozen_string_literal: true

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

  it "renders aolv custom person fields" do
    render

    expect(rendered).to have_selector('input[name="person[title]"]')
    expect(rendered).to have_selector('input[name="person[sicard]"]')
    expect(rendered).to have_selector('input[name="person[iban]"]')
  end
end
