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
end
