# Copyright (c) 2026-2027, Aargauer OL-Verband. AGPL-3.0-or-later.

class Role::Treasurer < ::Role
  self.permissions = [:finance]
  self.two_factor_authentication_enforced = true
end
