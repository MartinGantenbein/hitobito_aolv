# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

class Role::Administrator < ::Role
  self.permissions = [:layer_and_below_full]
  self.two_factor_authentication_enforced = true
end
