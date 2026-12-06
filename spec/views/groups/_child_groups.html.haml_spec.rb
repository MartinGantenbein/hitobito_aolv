# frozen_string_literal: true

require "spec_helper"

describe "groups/_child_groups.html.haml" do
  let(:group) { groups(:top_group) }

  before do
    assign(:sub_groups, { "Clubs" => [group] })

    relation = double("relation")
    allow(Person).to receive(:in_or_below).with(group).and_return(relation)
    allow(relation).to receive(:where).and_return(relation)
    allow(relation).to receive(:not).and_return(relation)
    allow(relation).to receive(:count).and_return(2)
  end

  it "renders group link and member counts" do
    render

    expect(rendered).to have_link(group.to_s, href: group_path(group.id))
    expect(rendered).to have_css("td.right", text: "2")
    expect(rendered).to have_css("td.right", text: "6")
  end
end
