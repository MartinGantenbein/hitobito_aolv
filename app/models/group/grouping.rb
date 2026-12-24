# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

class Group::Grouping < ::Group
  self.layer = false

  self.event_types = []

  children Group::Grouping

  ### ROLES
  class Member < Role::Member
  end

  class ExternalMember < Role::ExternalMember
  end

  roles Member, ExternalMember
end
