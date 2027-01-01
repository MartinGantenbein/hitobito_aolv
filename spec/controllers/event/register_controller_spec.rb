# frozen_string_literal: true

# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"

describe Event::RegisterController do
  render_views

  it "renders the separate event registration fields without AOLV person-form inputs" do
    event = events(:top_event)
    event.update!(external_applications: true, application_opening_at: 1.day.ago,
      application_closing_at: 1.day.from_now)
    allow(Truemail).to receive(:valid?).with("new-person@example.com").and_return(true)

    post :check, params: {
      group_id: event.groups.first.id, id: event.id, person: {email: "new-person@example.com"}
    }

    expect(response).to render_template("register")
    expect(response.body).to have_selector('input[name$="[first_name]"]', count: 1)
    expect(response.body).to have_selector('input[name$="[last_name]"]', count: 1)
    expect(response.body).to have_selector('input[name$="[email]"]', count: 1)
    expect(response.body).to have_no_selector('input[name$="[title]"]', visible: :all)
    expect(response.body).to have_no_selector('input[name$="[sicard]"]', visible: :all)
    expect(response.body).to have_no_selector('input[name$="[iban]"]', visible: :all)
  end
end
