# frozen_string_literal: true

require "spec_helper"

describe "pages/datenschutz.html.erb" do
  it "renders datenschutz information" do
    render

    expect(rendered).to include("Datenschutzerkl")
  end
end
