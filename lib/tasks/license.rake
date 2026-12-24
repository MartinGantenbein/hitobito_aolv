# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

namespace :app do
  namespace :license do
    task :config do
      @licenser = Licenser.new("hitobito_aolv",
        "Aargauer OL Verband AOLV",
        "https://github.com/hitobito/hitobito_aolv")
    end
  end
end
