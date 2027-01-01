# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

module Aolv::PeopleController
  extend ActiveSupport::Concern

  included do
    self.permitted_attrs += [:title, :sicard, :iban]
  end
end
