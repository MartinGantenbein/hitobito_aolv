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
end
