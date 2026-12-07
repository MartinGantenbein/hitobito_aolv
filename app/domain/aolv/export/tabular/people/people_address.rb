module Aolv::Export::Tabular::People
  module PeopleAddress
    def person_attributes
      [:title] + super
    end
  end
end