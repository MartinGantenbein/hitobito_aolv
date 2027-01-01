# Copyright (c) 2026-2027, Aargauer OL-Verband. AGPL-3.0-or-later.

module HitobitoAolv
  class Wagon < Rails::Engine
    include Wagons::Wagon

    # Set the required application version.
    app_requirement ">= 0"

    # Add a load path for this specific wagon
    config.autoload_paths += %W[
      #{config.root}/app/abilities
      #{config.root}/app/domain
      #{config.root}/app/jobs
    ]

    config.to_prepare do
      # extend application classes here

      Role::Permissions << :household_read unless Role::Permissions.include?(:household_read)

      AbilityDsl::UserContext.include Aolv::UserContext
      PersonAbility.include Aolv::PersonAbility
      PersonReadables.prepend Aolv::PersonReadables

      # models
      Group.include Aolv::Group
      Person.prepend Aolv::Person

      # decorators
      RoleDecorator.prepend Aolv::RoleDecorator

      # domain
      Export::Tabular::People::PeopleAddress.prepend Aolv::Export::Tabular::People::PeopleAddress

      # controllers
      PeopleController.include Aolv::PeopleController
    end

    initializer "aolv.add_settings" do |_app|
      Settings.add_source!(File.join(paths["config"].existent, "settings.yml"))
      Settings.reload!
    end

    initializer "aolv.add_inflections" do |_app|
      ActiveSupport::Inflector.inflections do |inflect|
        # inflect.irregular 'census', 'censuses'
      end
    end

    private

    def seed_fixtures
      fixtures = root.join("db", "seeds")
      ENV["NO_ENV"] ? [fixtures] : [fixtures, File.join(fixtures, Rails.env)] # rubocop:disable Rails/EnvironmentVariableAccess -- Seed initialization
    end
  end
end
