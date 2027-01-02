# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Role diagram", type: :request do
  it "serves the interactive SVG without requiring authentication" do
    get "/groups_roles.svg"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("image/svg+xml")
    expect(response.body).to include("function hideOthers", 'onmouseover="hideOthers(evt)"')
    expect(response.headers["Content-Security-Policy"]).to include(
      "default-src 'none'", "script-src 'unsafe-inline'", "style-src 'unsafe-inline'",
      "sandbox allow-scripts", "frame-ancestors 'none'"
    )
  end

  it "includes the diagram in the wagon package" do
    gemspec = Gem::Specification.load(HitobitoAolv::Wagon.root.join("hitobito_aolv.gemspec").to_s)

    expect(gemspec.files).to include("doc/groups_roles.svg")
  end

  it "uses inclusive language in labels and role tooltips" do
    get "/groups_roles.svg"

    svg = Nokogiri::XML(response.body)
    expect(svg.at_xpath("//*[@id='text4915']").text).to eq("Administrator:in")
    expect(svg.at_xpath("//*[@id='text4919']").text).to eq("Leitende")
    expect(svg.at_xpath("//*[@id='title4324-7']").text).to eq("NWK-Trainer:in")
    expect(svg.at_xpath("//*[@id='title4326-8-8-7-3']").text).to eq("externe Lagerleitungsperson")
  end

  it "distinguishes members with and without two-factor authentication in the legend" do
    get "/groups_roles.svg"

    svg = Nokogiri::XML(response.body)
    expect(svg.xpath("//*[@id='text4923']/*").map(&:text)).to eq(["Mitglieder mit 2FA"])
    expect(svg.xpath("//*[@id='text4927']/*").map(&:text)).to eq(["externe Mitglieder", "mit 2FA"])
    expect(svg.xpath("//*[@id='member-without-2fa-label']/*").map(&:text)).to eq(["Mitglied ohne 2FA"])
  end

  it "explains household and parent access symbols in the legend" do
    get "/groups_roles.svg"

    svg = Nokogiri::XML(response.body)
    expect(svg.xpath("//*[@id='household-legend-label']/*").map(&:text))
      .to eq(["gleicher Haushalt"])
    expect(svg.xpath("//*[@id='parent-access-legend-label']/*").map(&:text))
      .to eq(["Elternzugang"])
    expect(svg.xpath("//*[@id='child-legend-label']/*").map(&:text))
      .to eq(["selbes Kind"])
    expect(svg.at_xpath("//*[@id='household-note']")).to be_nil
  end

  it "renders the entire diagram on an opaque background in dark mode" do
    get "/groups_roles.svg"

    svg = Nokogiri::XML(response.body)
    background = svg.at_xpath("/*[local-name()='svg']/*[@id='diagram-background']")
    expect(background).not_to be_nil
    expect(%w[x y width height].map { |attribute| background[attribute] }).to eq(svg.root["viewBox"].split)
    expect(background["fill"]).to eq("#ffffff")
    expect(background["pointer-events"]).to eq("none")
    expect(background.next_element["id"]).to eq("layer1")
  end
end
