# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Role diagram", type: :feature, js: true do
  it "has even margins around the diagram" do
    visit "/groups_roles.svg"

    margins = page.evaluate_script(<<~JS)
      (() => {
        const svg = document.documentElement;
        const viewBox = svg.viewBox.baseVal;
        const rootInverse = svg.getCTM().inverse();
        const points = [...document.querySelectorAll("#layer1 path, #layer1 rect, #layer1 circle, #layer1 text")]
          .flatMap(element => {
            const box = element.getBBox();
            if (!box.width || !box.height) return [];
            const matrix = rootInverse.multiply(element.getCTM());
            return [
              new DOMPoint(box.x, box.y),
              new DOMPoint(box.x + box.width, box.y),
              new DOMPoint(box.x, box.y + box.height),
              new DOMPoint(box.x + box.width, box.y + box.height)
            ].map(point => point.matrixTransform(matrix));
          });
        const xs = points.map(point => point.x);
        const ys = points.map(point => point.y);
        return [
          Math.min(...xs) - viewBox.x,
          Math.min(...ys) - viewBox.y,
          viewBox.x + viewBox.width - Math.max(...xs),
          viewBox.y + viewBox.height - Math.max(...ys)
        ];
      })()
    JS

    expect(margins).to all(be_between(4, 7))
  end

  it "keeps the longest legend labels within the right margin with wider text" do
    visit "/groups_roles.svg"

    margins = page.evaluate_script(<<~JS)
      (() => {
        const svg = document.documentElement;
        const inverse = svg.getCTM().inverse();
        return ["text4923", "text4927", "member-without-2fa-label"].map(id => {
          const element = document.getElementById(id);
          element.querySelector("tspan").style.letterSpacing = "0.5px";
          const box = element.getBBox();
          const right = new DOMPoint(box.x + box.width, box.y)
            .matrixTransform(inverse.multiply(element.getCTM())).x;
          return svg.viewBox.baseVal.x + svg.viewBox.baseVal.width - right;
        });
      })()
    JS

    expect(margins).to all(be >= 4)
  end

  it "orders and evenly spaces the legend symbols" do
    visit "/groups_roles.svg"

    centers = page.evaluate_script(<<~JS)
      (() => {
        const layer = document.getElementById("layer1");
        const inverse = layer.getCTM().inverse();
        return [
          "admin", "admin-0", "leader", "g5914-4", "member-without-2fa-legend", "g5920-0"
        ]
          .map(id => {
            const element = document.getElementById(id);
            const box = element.getBBox();
            return new DOMPoint(box.x + box.width / 2, box.y + box.height / 2)
              .matrixTransform(inverse.multiply(element.getCTM())).y;
          });
      })()
    JS

    spacing = centers.each_cons(2).map { |first, second| second - first }
    expect(spacing).to all(be > 0)
    expect(spacing.max - spacing.min).to be < 0.1
    expect(page.evaluate_script('document.getElementById("member-without-2fa-label").textContent'))
      .not_to include("(mit Login)")
  end

  it "aligns the special symbols in a row without overlapping labels" do
    visit "/groups_roles.svg"

    layout = page.evaluate_script(<<~JS)
      (() => {
        const inverse = document.getElementById("layer1").getCTM().inverse();
        const items = ["household", "parent-access", "child"].map(name => {
          const symbol = document.getElementById(`${name}-legend-symbol`);
          const label = document.getElementById(`${name}-legend-label`);
          const symbolBox = symbol.getBBox();
          const labelBox = label.getBBox();
          const symbolMatrix = inverse.multiply(symbol.getCTM());
          const labelMatrix = inverse.multiply(label.getCTM());
          const center = new DOMPoint(
            symbolBox.x + symbolBox.width / 2, symbolBox.y + symbolBox.height / 2
          ).matrixTransform(symbolMatrix);
          const symbolRight = new DOMPoint(symbolBox.x + symbolBox.width, symbolBox.y)
            .matrixTransform(symbolMatrix);
          const top = new DOMPoint(labelBox.x, labelBox.y).matrixTransform(labelMatrix);
          const right = new DOMPoint(labelBox.x + labelBox.width, labelBox.y).matrixTransform(labelMatrix);
          return {x: center.x, y: center.y, top: top.y, right: right.x, gap: top.x - symbolRight.x};
        });
        const legend = document.getElementById("admin");
        const legendBox = legend.getBBox();
        const legendLeft = new DOMPoint(legendBox.x, legendBox.y)
          .matrixTransform(inverse.multiply(legend.getCTM())).x;
        const diagramBottom = Math.max(...["rect3690-6-6", "rect3690-2-0-5-6"].map(id => {
          const element = document.getElementById(id);
          const box = element.getBBox();
          return new DOMPoint(box.x, box.y + box.height).matrixTransform(inverse.multiply(element.getCTM())).y;
        }));
        return {items, legendLeft, diagramBottom};
      })()
    JS

    items = layout["items"]
    heights = items.map { |item| item["y"] }
    expect(heights.max - heights.min).to be < 0.1
    expect(items.map { |item| item["gap"] }).to all(be_between(3, 4))
    items.each_cons(2) { |first, second| expect(first["right"]).to be < second["x"] }
    expect(items.last["right"]).to be < layout["legendLeft"]
    expect(items.map { |item| item["top"] }.min).to be > layout["diagramBottom"]
  end

  it "shows a member without two-factor authentication and their managed child" do
    visit "/groups_roles.svg"

    find("#aolv_club2_no2fa", visible: :all).hover

    expect(page).to have_css("#aolv_club2_no2fa[opacity='1']", visible: :all)
    expect(page).to have_css("#aolv_club2_member[opacity='1']", visible: :all)
    expect(page).to have_css("#aolv_club2_members[opacity='0']", visible: :all)
    expect(page).to have_css("#aolv_club2_admin[opacity='0']", visible: :all)
    expect(page).to have_css("#aolv_club2_grp1_member[opacity='1']", visible: :all)
    expect(page).to have_css("#aolv_club2_grp1_members[opacity='0']", visible: :all)
    expect(page).to have_css("#aolv_club2_team2_member[opacity='1']", visible: :all)
    expect(page).to have_css("#aolv_club2_team2_members[opacity='0']", visible: :all)
    expect(page).to have_css("#child-club-member[opacity='1']", visible: :all)
    expect(page).to have_css("#child-youth-member[opacity='1']", visible: :all)
    expect(page).to have_css("#child-trip-member[opacity='1']", visible: :all)
    expect(page).to have_css("#parent-access-link[opacity='1']", visible: :all)

    page.execute_script(
      'document.getElementById("aolv_club2_no2fa").dispatchEvent(new MouseEvent("mouseleave"))'
    )
    expect(page).to have_css("#aolv_club2_member[opacity='1']", visible: :all)

    %w[aolv_club2_member aolv_club2_grp1_member aolv_club2_team2_member].each do |role|
      page.execute_script(
        'document.getElementById(arguments[0]).dispatchEvent(new MouseEvent("mouseover"))',
        role
      )
      expect(page).to have_css("#aolv_club2_member[opacity='1']", visible: :all)
      expect(page).to have_css("#aolv_club2_grp1_member[opacity='1']", visible: :all)
      expect(page).to have_css("#aolv_club2_team2_member[opacity='1']", visible: :all)
      expect(page).to have_css("#aolv_club2_members[opacity='0.5']", visible: :all)
      expect(page).to have_css("#aolv_club2_grp1_members[opacity='0.5']", visible: :all)
      expect(page).to have_css("#aolv_club2_team2_members[opacity='0.5']", visible: :all)
      expect(page).to have_css("#aolv_club2_no2fa[opacity='0.5']", visible: :all)
      expect(page).to have_css("#aolv_club2_grp1_grp1_member[opacity='0']", visible: :all)
    end

    page.execute_script(
      'document.getElementById("aolv_club2_team2_admin").dispatchEvent(new MouseEvent("mouseover"))'
    )
    expect(page).to have_css("#aolv_club2_member[opacity='1']", visible: :all)
    expect(page).to have_css("#aolv_club2_grp1_member[opacity='1']", visible: :all)
    expect(page).to have_css("#aolv_club2_team2_member[opacity='1']", visible: :all)
    expect(page).to have_css("#aolv_club2_grp1_members[opacity='0']", visible: :all)

    page.execute_script(
      'document.getElementById("aolv_club2_team2_ext").dispatchEvent(new MouseEvent("mouseover"))'
    )
    expect(page).to have_css("#aolv_club2_member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#aolv_club2_grp1_member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#aolv_club2_team2_member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#aolv_club2_grp1_members[opacity='0']", visible: :all)

    page.execute_script(
      'document.getElementById("aolv_club2_admin").dispatchEvent(new MouseEvent("mouseover"))'
    )
    expect(page).to have_css("#aolv_club2_no2fa[opacity='1']", visible: :all)

    page.execute_script(
      'document.getElementById("aolv_club1_member").dispatchEvent(new MouseEvent("mouseover"))'
    )
    expect(page).to have_css("#parent-access-link[opacity='0']", visible: :all)
  end

  it "shows household members across groups as readable, not editable" do
    visit "/groups_roles.svg"

    page.execute_script(
      'document.getElementById("aolv_club1_member").dispatchEvent(new MouseEvent("mouseover"))'
    )

    expect(page).to have_css("#aolv_club1_team1_member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#household-team-member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#aolv_club2_grp1_grp1_ext[opacity='0.5']", visible: :all)
    expect(page).to have_css("#household-external-member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#aolv_club1_team1_members[opacity='0']", visible: :all)
    expect(page).to have_css("#aolv_club2_grp1_grp1_exts[opacity='0']", visible: :all)

    page.execute_script(
      'document.getElementById("aolv_club1_team1_member").dispatchEvent(new MouseEvent("mouseover"))'
    )
    expect(page).to have_css("#aolv_club1_member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#household-club-member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#aolv_club2_grp1_grp1_ext[opacity='0.5']", visible: :all)
    expect(page).to have_css("#aolv_club1_members[opacity='0']", visible: :all)

    page.execute_script(
      'document.getElementById("aolv_club2_grp1_grp1_ext").dispatchEvent(new MouseEvent("mouseover"))'
    )
    expect(page).to have_css("#aolv_club1_member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#aolv_club1_team1_member[opacity='0.5']", visible: :all)
    expect(page).to have_css("#household-external-member[opacity='1']", visible: :all)
    expect(page).to have_css("#aolv_club1_members[opacity='0']", visible: :all)
    expect(page).to have_css("#aolv_club2_member[opacity='0']", visible: :all)

    page.execute_script(
      'document.getElementById("aolv_club2_grp1_grp1_ext").dispatchEvent(new MouseEvent("mouseout"))'
    )
    expect(page).to have_css("#aolv_club1_team1_member[opacity='1']", visible: :all)
    expect(page).to have_css("#household-club-member[opacity='1']", visible: :all)
    expect(page).to have_css("#household-team-member[opacity='1']", visible: :all)
    expect(page).to have_css("#household-external-member[opacity='1']", visible: :all)
  end
end
