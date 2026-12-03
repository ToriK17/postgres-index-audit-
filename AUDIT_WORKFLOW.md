# Audit Workflow

A step-by-step process for auditing PostgreSQL indexes safely in a production environment.

---

## Phase 1: Inventory

**Goal:** Understand what indexes exist and what they cover.

1. Run `sql/inventory.sql` to get a full list of indexes, their tables, columns, size, and type.
2. Export results to `templates/index_audit.csv`.
3. Note indexes that are large (>10 MB) or on high-traffic tables — these are the highest-value audit targets.

---

## Phase 2: Usage Analysis

**Goal:** Identify indexes that are never (or rarely) used by the query planner.

1. Ensure `pg_stat_statements` is enabled:
   ```sql
   CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
   ```
2. Wait for a representative traffic window (minimum 24 hours; ideally 1 full week).
3. Run `sql/index_usage.sql` to pull scan counts from `pg_stat_user_indexes`.
4. Flag indexes with `idx_scan = 0` or very low scan counts relative to table writes.
5. Run `sql/query_patterns.sql` to cross-reference slow queries — a zero-scan index might still be needed for an infrequent but critical query.

---

## Phase 3: Constraint Verification

**Goal:** Ensure no flagged index silently backs a constraint.

1. Run `sql/constraint_checks.sql` to map indexes to primary keys, unique constraints, and foreign keys.
2. Remove any constraint-backed indexes from your removal candidates list.
3. For foreign key indexes: verify the FK exists and the referenced table has adequate coverage.

---

## Phase 4: Partition Review (if applicable)

**Goal:** Confirm index coverage is consistent across all partitions.

1. Run `sql/partition_usage.sql` to list indexes per partition.
2. Look for partitions missing indexes that exist on siblings — these are gaps, not candidates for removal.
3. Confirm parent-level indexes vs. partition-level indexes match your query patterns.

---

## Phase 5: Decision & Documentation

**Goal:** Build a defensible list of indexes to remove or add.

1. For each removal candidate, fill in all columns in `templates/index_audit.csv`:
   - Table, index name, columns, size, last scan date, rationale
2. Have a second engineer review the list.
3. Confirm the rollback plan is ready (`templates/rollback_plan.md`).

---

## Phase 6: Removal

**Goal:** Drop indexes safely with minimal production risk.

1. Work through `templates/removal_checklist.md` for each index before executing.
2. Use `DROP INDEX CONCURRENTLY` to avoid locking:
   ```sql
   DROP INDEX CONCURRENTLY index_name;
   ```
3. In Rails, use the migration pattern in `examples/rails_migration.rb`.
4. Deploy during low-traffic periods when possible.
5. Monitor query performance for 24–48 hours post-removal.

---

## Phase 7: Post-Audit Review

1. Re-run `sql/index_usage.sql` after one traffic cycle to confirm no regressions.
2. Update `templates/index_audit.csv` with final status for each index.
3. Document decisions in your team's runbook or ADR log.
