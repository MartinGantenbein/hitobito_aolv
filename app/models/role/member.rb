# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

class Role::Member < ::Role
  self.permissions = [:group_read]
end
