# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

load File.expand_path("../app_root.rb", __FILE__)

source "https://rubygems.org"

# Declare your gem's dependencies in hitobito_aolv.gemspec.
# Bundler will treat runtime dependencies like base dependencies, and
# development dependencies will be added by default to the :development group.
gemspec

# Load application Gemfile for all application dependencies.
eval_gemfile File.expand_path("Gemfile", ENV["APP_ROOT"])

group :development, :test do
  # Explicitly define the path for dependencies on other wagons.
  # gem 'hitobito_other_wagon', :path => "#{ENV['APP_ROOT']}/vendor/wagons"
end
