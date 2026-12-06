# frozen_string_literal: true

require "spec_helper"

describe "event/participations/_actions_index.html.haml" do
  let(:group) { groups(:top_group) }
  let(:event) { events(:top_event) }
  let(:participation) { event_participations(:top) }

  before do
    assign(:group, group)
    assign(:event, event)
    allow(event).to receive(:new_role).and_return(Event::Role.new) if event.respond_to?(:new_role) == false
    allow(view).to receive(:entries).and_return([participation])
    allow(view).to receive(:parent).and_return(group)
    allow(view).to receive(:can?).and_return(false)
    allow(view).to receive(:dropdown_people_export).and_return("EXPORT")
    allow(view).to receive(:invoice_button).and_return("INVOICE")
  end

  it "renders export dropdown for editors using full participation ability" do
    allow(view).to receive(:can?).with(:edit, group).and_return(true)
    allow(view).to receive(:can?).with(:index_full_participations, event).and_return(true)

    render

    expect(view).to have_received(:dropdown_people_export).with(true)
    expect(rendered).to include("EXPORT")
  end

  it "does not render export dropdown for non-editors" do
    render

    expect(view).not_to have_received(:dropdown_people_export)
    expect(rendered).not_to include("EXPORT")
  end
end
