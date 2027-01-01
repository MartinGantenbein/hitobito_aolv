# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

module Aolv::RoleDecorator
  def for_oauth
    super.merge(permissions: object.permissions.uniq)
  end
end
