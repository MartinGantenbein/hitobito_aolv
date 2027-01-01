# Copyright (c) 2027, Aargauer OL-Verband. AGPL-3.0-or-later.

module Aolv::PersonAbility
  extend ActiveSupport::Concern

  included do
    on(Person) do
      permission(:household_read).may(:show, :show_details, :index_messages).in_same_household
    end
  end

  def in_same_household
    user_context.household_person_ids.include?(person.id)
  end
end
