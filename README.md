# postgres-index-audit

A collection of SQL scripts and templates for auditing PostgreSQL indexes — identifying unused, redundant, or missing indexes to improve query performance and reduce write overhead.

## Structure

```
postgres-index-audit/
├── sql/
│   ├── inventory.sql            # Full index inventory across all tables
│   ├── index_usage.sql          # Usage stats from pg_stat_user_indexes
│   ├── constraint_checks.sql    # Indexes backing constraints (PK, FK, unique)
│   ├── query_patterns.sql       # Slow queries and missing index candidates
│   └── partition_usage.sql      # Index coverage across partitioned tables
├── templates/
│   ├── index_audit.csv          # Spreadsheet template for tracking findings
│   ├── removal_checklist.md     # Pre-removal verification steps
│   └── rollback_plan.md         # Rollback procedure for dropped indexes
└── examples/
    ├── sample_schema.sql        # Example schema to test scripts against
    └── rails_migration.rb       # Rails migration pattern for safe index removal
```

## Usage

### 1. Run the inventory

```sql
\i sql/inventory.sql
```

### 2. Check usage statistics

```sql
\i sql/index_usage.sql
```

Compare results against `templates/index_audit.csv` to track candidates for removal.

### 3. Verify constraints before dropping

```sql
\i sql/constraint_checks.sql
```

### 4. Follow the removal checklist

See `templates/removal_checklist.md` before dropping any index in production.

## Prerequisites

- PostgreSQL 12+
- `pg_stat_statements` extension enabled (for `query_patterns.sql`)
- Read access to `pg_catalog` and `pg_stat_user_indexes`

## Notes

- Usage stats reset on server restart. Run `index_usage.sql` after a full traffic cycle (at least 24–48 hours of production load).
- Never drop an index that backs a unique or foreign key constraint without first dropping the constraint or replacing it.
- Always have a rollback plan. See `templates/rollback_plan.md`.
