# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

module Aolv::Person
  extend ActiveSupport::Concern

  prepended do
    Person::PUBLIC_ATTRS << :title unless Person::PUBLIC_ATTRS.include?(:title)
    self.used_attributes = used_attributes + [:title] unless used_attributes.include?(:title)
  end

  def full_name(format = :default)
    case format
    when :list, :print_list then super
    else "#{title} #{super}".strip
    end
  end

  # Only member grants depend on 2FA; other grants remain class-based.
  def permission?(permission)
    roles.any? do |role|
      grants = role.is_a?(Role::Member) ? role.permissions : role.class.permissions
      grants.include?(permission)
    end
  end

  def member_two_factor_active?
    unless has_attribute?(:two_factor_authentication) && has_attribute?(:encrypted_two_fa_secret)
      raise ActiveModel::MissingAttributeError, "2FA fields must be selected for member permissions"
    end

    totp? && two_factor_authentication_registered?
  end
end
