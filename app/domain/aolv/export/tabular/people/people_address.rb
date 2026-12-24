# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

module Aolv::Export::Tabular::People
  module PeopleAddress
    def person_attributes
      [:title] + super
    end
  end
end
