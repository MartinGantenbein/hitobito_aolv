# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

class Role::Treasurer < ::Role
  self.permissions = [:finance]
end
