# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

class PagesController < ApplicationController
  skip_before_action :authenticate_person!
  skip_authorization_check

  def datenschutz
  end
end
