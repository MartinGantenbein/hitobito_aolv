# frozen_string_literal: true

require "spec_helper"

describe "people/_attrs.html.haml" do
  let(:top_group) { groups(:top_group) }
  let(:group) { groups(:bottom_layer_one) }
  let(:person) { people(:bottom_member) }
  let(:current_user) { people(:top_leader) }

  before do
    assign(:group, group)
    assign(:tags, [])
    allow(view).to receive_messages(parent: top_group)
    allow(view).to receive_messages(entry: PersonDecorator.decorate(person))
    allow(controller).to receive(:current_user).and_return(current_user)
    allow(view).to receive(:current_user).and_return(current_user)
  end

  it "renders core person sections but not qualifications" do
    render

    expect(rendered).to have_content("Aktive Rollen")
    expect(rendered).not_to have_content(Person.human_attribute_name(:qualification))
  end
end
