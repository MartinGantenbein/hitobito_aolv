# frozen_string_literal: true

require "spec_helper"

describe "groups/_child_groups.html.haml" do
  let(:group) { groups(:top_group) }

  context "with member counts" do
    before do
      assign(:sub_groups, {"Clubs" => [group]})

      relation = double("relation")
      allow(Person).to receive(:in_or_below).with(group).and_return(relation)
      allow(relation).to receive(:where).and_return(relation)
      allow(relation).to receive(:count).and_return(2)
    end

    it "renders group link and member counts" do
      render

      expect(rendered).to have_link(group.to_s, href: group_path(group.id))
      expect(rendered).to have_css("td.right", text: "2")
      expect(rendered).to have_css("td.right", text: "6")
    end
  end

  ["Team", "Grouping"].each do |group_type|
    it "counts #{group_type} external members only as external" do
      root = Group::Root.create!(name: "AOLV")
      team = Group::Team.create!(name: "Team", parent: root)
      member_group = if group_type == "Team"
        team
      else
        Group::Grouping.create!(name: "Grouping", parent: team)
      end
      person = Person.create!(first_name: "External", last_name: "Member",
        birthday: Date.new(2000, 1, 1))
      member_group.class::ExternalMember.create!(group: member_group, person: person)
      assign(:sub_groups, {"Clubs" => [member_group]})

      render

      expect(Nokogiri::HTML.fragment(rendered).css("tbody td.right").map(&:text).map(&:strip))
        .to eq(%w[0 0 0 0 1])
    end
  end
end
