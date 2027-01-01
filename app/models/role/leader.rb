# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

class Role::Leader < ::Role
  self.permissions = [:layer_and_below_read]
  self.two_factor_authentication_enforced = true
end
