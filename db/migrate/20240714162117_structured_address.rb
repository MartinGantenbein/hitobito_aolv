class StructuredAddress < ActiveRecord::Migration[6.1]
  def change
    # This migration was designed for MySQL but the core now uses PostgreSQL.
    # The address column was removed in core migration 20240613103445.
    # This migration is now a no-op to allow wagon migrations to continue.
  end
  
  def down
    # Nothing to do since this is a no-op
  end
end
