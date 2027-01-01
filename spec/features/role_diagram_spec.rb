# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Role diagram", type: :feature, js: true do
  it "shows which people a role can see on hover" do
    visit "/groups_roles.svg"

    find("#aolv_club1_member", visible: :all).hover

    expect(page).to have_css("#aolv_club1_team1_member[opacity='0']", visible: :all)

    page.execute_script(
      'document.getElementById("aolv_club1_member").dispatchEvent(new MouseEvent("mouseout"))'
    )

    expect(page).to have_css("#aolv_club1_team1_member[opacity='1']", visible: :all)
  end
end
