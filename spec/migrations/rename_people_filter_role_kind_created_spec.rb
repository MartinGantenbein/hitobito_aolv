# frozen_string_literal: true

# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

require "spec_helper"
require "open3"
require "tmpdir"

describe "core 2.11.21 saved-filter migration" do
  around do |example|
    example.run
  ensure
    PeopleFilter.reset_column_information
  end

  before do
    PeopleFilter.connection.remove_column(:people_filters, :visible)
    PeopleFilter.reset_column_information
    stub_const("RenamePeopleFilterRoleKindCreated", Class.new(ActiveRecord::Migration[8.0]))
  end

  it "renames saved role filters before visible exists and preserves unrelated filter data" do
    created = saved_filter("created")
    deleted = saved_filter("deleted")
    original_chain = created.filter_chain.to_hash.deep_stringify_keys
    original_attributes = created.attributes.except("filter_chain", "updated_at")
    deleted_attributes = deleted.attributes_before_type_cast

    with_patched_migration do
      RenamePeopleFilterRoleKindCreated.new.migrate(:up)
    end

    original_chain.fetch("role")["kind"] = "started"
    expect(created.reload.filter_chain.to_hash.deep_stringify_keys).to eq(original_chain)
    expect(created.attributes.except("filter_chain", "updated_at")).to eq(original_attributes)
    expect(deleted.reload.attributes_before_type_cast).to eq(deleted_attributes)
  end

  def saved_filter(kind)
    filter = PeopleFilter.new(
      name: "Saved #{kind} filter",
      group: groups(:bottom_layer_one),
      filter_chain: {
        role: {
          kind: kind,
          role_types: [Role.all_types.first.sti_name],
          start_at: "2020-01-01",
          finish_at: "2030-01-01",
          include_archived: "true"
        }
      }
    )
    filter.save!(validate: false)
    filter.reload
  end

  def with_patched_migration
    relative = "db/migrate/20251118111642_rename_people_filter_role_kind_created.rb"
    patch = HitobitoAolv::Wagon.root.join("docker/core-2.11.21-migrations.patch")
    Dir.mktmpdir("aolv migration spec ") do |directory|
      path = File.join(directory, relative)
      FileUtils.mkdir_p(File.dirname(path))
      FileUtils.cp(Rails.root.join(relative), path)
      _stdout, stderr, status = Open3.capture3(
        {"GIT_CEILING_DIRECTORIES" => directory},
        "git", "-C", directory, "apply", "--", patch.to_s
      )
      expect(status.success?).to be(true), stderr
      load path
      yield
    end
  end
end
