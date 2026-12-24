# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

class Role::ExternalMember < Role::Member
  self.visible_from_above = false
  self.kind = :external
end
