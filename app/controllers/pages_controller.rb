# Copyright (c) 2026-2027, Aargauer OL-Verband. AGPL-3.0-or-later.

class PagesController < ApplicationController
  skip_before_action :authenticate_person!
  skip_authorization_check

  def datenschutz
  end

  def groups_roles
    response.headers["Content-Security-Policy"] =
      "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; " \
      "sandbox allow-scripts; frame-ancestors 'none'"
    send_file HitobitoAolv::Wagon.root.join("doc/groups_roles.svg"),
      type: "image/svg+xml", disposition: "inline"
  end
end
