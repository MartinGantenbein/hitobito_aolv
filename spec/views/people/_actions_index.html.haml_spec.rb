# frozen_string_literal: true

require "spec_helper"

describe "people/_actions_index.html.haml" do
  let(:group) { groups(:top_group) }

  before do
    assign(:group, group)
    allow(view).to receive(:parent).and_return(group)
    allow(view).to receive(:can?).and_return(false)
    allow(view).to receive(:index_full_ability?).and_return(true)
    allow(view).to receive(:dropdown_people_export).and_return("EXPORT")
    allow(view).to receive(:invoice_button).and_return("INVOICE")
    allow(view).to receive(:new_group_role_path).and_return("/roles/new")
    allow(view).to receive(:new_group_csv_imports_path).and_return("/imports/new")
    allow(view).to receive(:group_person_duplicates_path).and_return("/duplicates")
  end

  it "renders export dropdown for editors and export extension hook" do
    allow(view).to receive(:can?).with(:edit, group).and_return(true)

    render

    expect(view).to have_received(:dropdown_people_export).with(true)
    expect(rendered).to include("EXPORT")
  end
end
