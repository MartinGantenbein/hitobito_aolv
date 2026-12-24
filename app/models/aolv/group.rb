# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

module Aolv::Group
  extend ActiveSupport::Concern

  included do
    # Define additional used attributes
    # self.used_attributes += [:website, :bank_account, :description]
    # self.superior_attributes = [:bank_account]

    root_types Group::Root
  end
end
