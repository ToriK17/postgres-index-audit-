-- index_usage.sql
-- Index usage statistics from pg_stat_user_indexes.
-- Highlights indexes with zero or very low scan counts relative to table writes.
-- Stats reset on pg_stat_reset() or server restart — run after a full traffic cycle.

SELECT
    s.schemaname                                         AS schema_name,
    s.relname                                            AS table_name,
    s.indexrelname                                       AS index_name,
    s.idx_scan                                           AS index_scans,
    s.idx_tup_read                                       AS tuples_read,
    s.idx_tup_fetch                                      AS tuples_fetched,
    t.n_tup_ins + t.n_tup_upd + t.n_tup_del             AS total_writes,
    pg_size_pretty(pg_relation_size(s.indexrelid))       AS index_size,
    pg_relation_size(s.indexrelid)                       AS index_size_bytes,
    CASE
        WHEN s.idx_scan = 0 THEN 'NEVER USED'
        WHEN s.idx_scan < 50 THEN 'LOW USAGE'
        ELSE 'ACTIVE'
    END                                                  AS usage_status,
    stats_reset::date                                    AS stats_reset_date
FROM
    pg_stat_user_indexes  s
    JOIN pg_stat_user_tables t ON t.relid = s.relid
    CROSS JOIN (SELECT pg_stat_get_db_stat_reset_time(oid) AS stats_reset
                FROM pg_database WHERE datname = current_database()) r
WHERE
    s.schemaname NOT IN ('pg_catalog', 'pg_toast', 'information_schema')
ORDER BY
    s.idx_scan ASC,
    index_size_bytes DESC,
    s.schemaname,
    s.relname,
    s.indexrelname;
