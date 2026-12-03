# Index Removal Checklist

Complete every item before dropping an index in production.

---

## Before You Start

- [ ] Usage stats have been collected over a representative traffic window (minimum 48 hours; ideally 1 week).
- [ ] The index has been reviewed and approved by at least one other engineer.
- [ ] The rollback plan (`rollback_plan.md`) has been prepared and is ready to execute.
- [ ] A maintenance window or low-traffic period has been identified (if applicable).

---

## Constraint Verification

- [ ] Run `sql/constraint_checks.sql` — confirm the index does **not** appear in the output.
- [ ] If it does appear: stop. Drop or replace the constraint first, then proceed.

---

## Dependency Check

- [ ] Search application code and query logs for explicit `/*+ IndexScan(table index_name) */` hints or any direct references to the index name.
- [ ] Confirm no views, materialized views, or functions depend on this index indirectly via unique constraint enforcement.
- [ ] Check that no replication or logical decoding setup references the index.

---

## Impact Assessment

- [ ] Confirm the table size and typical query shapes. Use `EXPLAIN (ANALYZE, BUFFERS)` on the top queries against this table to verify the planner does not choose this index.
- [ ] For high-write tables: confirm that removing the index will not cause a secondary issue (e.g., FK violation scans becoming seq scans on the referenced table).

---

## Execution

- [ ] Use `DROP INDEX CONCURRENTLY` — never plain `DROP INDEX` on a live production table.
  ```sql
  DROP INDEX CONCURRENTLY schema_name.index_name;
  ```
- [ ] In Rails: use the migration pattern in `examples/rails_migration.rb` with `algorithm: :concurrently`.
- [ ] Confirm the command completed without error (concurrent drops can fail silently and leave an INVALID index — check with `\d table_name`).

---

## Post-Removal Monitoring

- [ ] Monitor query latency and error rates for 24–48 hours after removal.
- [ ] Re-run `sql/index_usage.sql` and `sql/query_patterns.sql` after one full traffic cycle.
- [ ] Update `templates/index_audit.csv` with final status: `dropped` and the date.
- [ ] If performance degrades: execute the rollback plan immediately.
