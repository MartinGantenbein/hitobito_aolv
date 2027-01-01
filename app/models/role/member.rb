# Copyright (c) 2026-2027, Aargauer OL-Verband. AGPL-3.0-or-later.

class Role::Member < ::Role
  self.permissions = [:group_read, :household_read]

  def permissions
    grants = super
    person&.member_two_factor_active? ? grants : grants - [:group_read]
  end
end
