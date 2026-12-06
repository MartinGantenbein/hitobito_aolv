# frozen_string_literal: true

require "spec_helper"

describe "people/_actions_show.html.haml" do
  let(:group) { groups(:top_group) }
  let(:person) { people(:bottom_member) }

  before do
    assign(:group, group)
    allow(view).to receive(:entry).and_return(PersonDecorator.decorate(person))
    allow(view).to receive(:parent).and_return(group)
    allow(view).to receive(:can?).and_return(false)
    allow(view).to receive(:may_impersonate?).and_return(false)
    allow(view).to receive(:dropdown_people_export).and_return("EXPORT")
    allow(view).to receive(:dropdown_people_login).and_return("LOGIN")
    allow(view).to receive(:invoice_button).and_return("INVOICE")
  end

  it "uses create_received_invoice permission for person invoice button" do
    allow(view).to receive(:can?).with(:create_received_invoice, anything).and_return(true)

    render

    expect(view).to have_received(:invoice_button).with(people: [PersonDecorator.decorate(person)])
    expect(rendered).to include("INVOICE")
  end
end
