# Copyright (c) 2027, Aargauer OL-Verband. AGPL-3.0-or-later.

module Aolv::UserContext
  def household_person_ids
    @household_person_ids ||= if user.household_key.present?
      Person.where(household_key: user.household_key).pluck(:id).to_set
    else
      Set.new
    end
  end
end
