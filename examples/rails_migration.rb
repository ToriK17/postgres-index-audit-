# rails_migration.rb
#
# Safe patterns for adding and removing indexes in Rails with PostgreSQL.
# All operations use `algorithm: :concurrently` to avoid locking production tables.
#
# IMPORTANT: Concurrent index operations cannot run inside a transaction.
# Rails wraps migrations in transactions by default — disable it with
# `disable_ddl_transaction!` whenever using `algorithm: :concurrently`.

class RemoveUnusedIndexesExample < ActiveRecord::Migration[7.1]
  disable_ddl_transaction!

  def up
    # Remove a single unused index
    remove_index :users, name: :index_users_on_created_at, algorithm: :concurrently

    # Remove a redundant index (email already covered by unique constraint)
    remove_index :users, name: :index_users_on_email, algorithm: :concurrently

    # Remove a low-cardinality index unlikely to help the planner
    remove_index :users, name: :index_users_on_status, algorithm: :concurrently

    # Remove a redundant single-column index superseded by a composite index
    # (index_orders_on_status is redundant with index_orders_on_status_created_at
    #  for queries that filter on status alone — verify before dropping)
    remove_index :orders, name: :index_orders_on_status, algorithm: :concurrently
  end

  def down
    # Rollback: recreate dropped indexes
    add_index :users, :created_at,
              name: :index_users_on_created_at,
              algorithm: :concurrently

    add_index :users, :email,
              name: :index_users_on_email,
              algorithm: :concurrently

    add_index :users, :status,
              name: :index_users_on_status,
              algorithm: :concurrently

    add_index :orders, :status,
              name: :index_orders_on_status,
              algorithm: :concurrently
  end
end

# ---------------------------------------------------------------------------
# Adding a new index concurrently
# ---------------------------------------------------------------------------
class AddMissingIndexExample < ActiveRecord::Migration[7.1]
  disable_ddl_transaction!

  def change
    # Simple index
    add_index :orders, :created_at,
              name: :index_orders_on_created_at,
              algorithm: :concurrently

    # Composite index for a common filter + sort pattern
    add_index :orders, %i[user_id status],
              name: :index_orders_on_user_id_and_status,
              algorithm: :concurrently

    # Partial index — only index rows matching a condition
    add_index :orders, :created_at,
              name: :index_orders_pending_on_created_at,
              where: "status = 'pending'",
              algorithm: :concurrently

    # Unique index
    add_index :users, :email,
              name: :index_users_on_email_unique,
              unique: true,
              algorithm: :concurrently
  end
end

# ---------------------------------------------------------------------------
# Replacing a redundant index with a better composite index (two-step)
# ---------------------------------------------------------------------------
class ReplaceIndexWithCompositeExample < ActiveRecord::Migration[7.1]
  disable_ddl_transaction!

  def up
    # Step 1: add the better composite index first
    add_index :orders, %i[status created_at],
              name: :index_orders_on_status_and_created_at,
              algorithm: :concurrently

    # Step 2: remove the now-redundant single-column index
    remove_index :orders, name: :index_orders_on_status, algorithm: :concurrently
  end

  def down
    add_index :orders, :status,
              name: :index_orders_on_status,
              algorithm: :concurrently

    remove_index :orders, name: :index_orders_on_status_and_created_at,
                 algorithm: :concurrently
  end
end
