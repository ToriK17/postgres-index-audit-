# Rollback Plan

Use this template to prepare a rollback for each index you plan to drop. Fill it in **before** executing the drop.

---

## Index Details

| Field              | Value |
|--------------------|-------|
| Schema             |       |
| Table              |       |
| Index name         |       |
| Index definition   |       |
| Dropped by         |       |
| Drop date          |       |

---

## Rollback Trigger Conditions

Recreate the index immediately if any of the following occur within 48 hours of removal:

- Query P99 latency on the affected table increases by more than 20%.
- A previously fast query plan switches to a sequential scan on a table > 1 MB.
- Error rates increase on endpoints that query the affected table.
- An explicit complaint from monitoring (Datadog, PgHero, New Relic, etc.).

---

## Rollback Command

Recreate with `CREATE INDEX CONCURRENTLY` to avoid locking production traffic:

```sql
CREATE INDEX CONCURRENTLY index_name
    ON schema_name.table_name (column1, column2);
```

> Replace with the exact definition from the **Index definition** row above.
> You can retrieve the original definition before dropping with:
> ```sql
> SELECT pg_get_indexdef(indexrelid)
> FROM pg_stat_user_indexes
> WHERE indexrelname = 'index_name';
> ```

---

## Rails Rollback Migration

If the index was dropped via a Rails migration, the rollback is:

```bash
bin/rails db:rollback STEP=1
```

Or add an explicit `add_index` in the `down` method (see `examples/rails_migration.rb`).

---

## Verification After Rollback

1. Confirm the index exists and is valid:
   ```sql
   SELECT indexname, indexdef
   FROM pg_indexes
   WHERE tablename = 'table_name' AND indexname = 'index_name';
   ```
2. Confirm `indisvalid = true`:
   ```sql
   SELECT indisvalid FROM pg_index
   WHERE indexrelid = 'index_name'::regclass;
   ```
3. Run `EXPLAIN (ANALYZE, BUFFERS)` on the affected queries to confirm the planner picks up the index.
4. Monitor latency for 15 minutes post-recreation.

---

## Notes

<!-- Any additional context, e.g. why the index was dropped, what triggered the rollback -->
