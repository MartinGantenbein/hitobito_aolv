# frozen_string_literal: true

require "spec_helper"

describe "shared/_section_table.html.haml" do
  it "renders section table and yielded rows" do
    allow(view).to receive(:section).and_yield

    render(inline: "= render('shared/section_table', title: 'My Title', collection: %w[a b]) { |item| content_tag(:td, item) }",
      type: :haml)

    expect(rendered).to have_css("table.table.table-basic")
    expect(rendered).to have_css("td", text: "a")
    expect(rendered).to have_css("td", text: "b")
  end
end
