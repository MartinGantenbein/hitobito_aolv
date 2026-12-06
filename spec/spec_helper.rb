# frozen_string_literal: true

load File.expand_path("../../app_root.rb", __FILE__)
ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../../Gemfile", __FILE__)
ENV["RAILS_USE_TEST_GROUPS"] ||= "1"

require File.join(ENV["APP_ROOT"], "spec", "spec_helper.rb")

Dir[HitobitoAolv::Wagon.root.join("spec/support/**/*.rb")].sort.each { |f| require f }

RSpec.configure do |config|
  config.fixture_paths = [Rails.root.join("spec/fixtures")]
  config.file_fixture_path = Rails.root.join("spec/fixtures/files").to_s
end

ActiveSupport::TestCase.file_fixture_path = Rails.root.join("spec/fixtures/files").to_s
