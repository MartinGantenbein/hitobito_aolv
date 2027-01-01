# Copyright (c) 2027, Aargauer OL-Verband. AGPL-3.0-or-later.

module Aolv::PersonReadables
  private

  def accessible_people
    scope = super
    return scope unless household_readable?

    Person.only_public_data.where(id: scope.reselect(Person.arel_table[:id])).or(household_scope)
  end

  def group_accessible_people
    return super unless household_readable?

    group_people = household_group_people
    scope = group_people.where(household_key: user.household_key)

    if full_group_read?
      scope = group_people
    elsif visible_group_read?
      scope = scope.or(group_people.visible_from_above(group))
    elsif contact_data_visible?
      scope = scope.or(group_people.contact_data_visible)
    end

    can :index, Person, scope
  end

  def household_readable?
    !is_a?(PersonFullReadables) &&
      user_context.all_permissions.include?(:household_read) &&
      user.household_key.present?
  end

  def full_group_read?
    read_permission_for_this_group? ||
      (respond_to?(:group_read_contact_data_in_this_group?, true) &&
        group_read_contact_data_in_this_group?)
  end

  def visible_group_read?
    layer_and_below_read_in_above_layer? ||
      (respond_to?(:layer_and_below_read_details_in_above_layer?, true) &&
        layer_and_below_read_details_in_above_layer?)
  end

  def household_scope
    household_base_scope.where(household_key: user.household_key)
  end

  def household_group_people
    household_base_scope.joins(roles_join).where(groups: {id: group.id})
  end

  def household_base_scope
    respond_to?(:base_scope, true) ? base_scope : Person.only_public_data
  end
end
