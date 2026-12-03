-- query_patterns.sql
-- Identifies slow queries and potential missing indexes using pg_stat_statements.
-- Requires: CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
-- Also surfaces sequential scans on large tables as missing index candidates.

-- Part 1: Slowest queries by total execution time
SELECT
    round(total_exec_time::numeric, 2)        AS total_exec_ms,
    calls,
    round(mean_exec_time::numeric, 2)         AS mean_exec_ms,
    round(stddev_exec_time::numeric, 2)       AS stddev_exec_ms,
    round((total_exec_time / nullif(sum(total_exec_time) OVER (), 0) * 100)::numeric, 2)
                                              AS pct_of_total,
    rows,
    left(query, 200)                          AS query_sample
FROM
    pg_stat_statements
WHERE
    query NOT ILIKE '%pg_stat%'
    AND query NOT ILIKE 'COMMIT%'
    AND query NOT ILIKE 'BEGIN%'
ORDER BY
    total_exec_ms DESC
LIMIT 25;

-- Part 2: Sequential scans on large tables (missing index candidates)
SELECT
    s.schemaname                                AS schema_name,
    s.relname                                   AS table_name,
    s.seq_scan                                  AS sequential_scans,
    s.seq_tup_read                              AS rows_read_via_seqscan,
    s.idx_scan                                  AS index_scans,
    pg_size_pretty(pg_total_relation_size(s.relid)) AS table_size,
    CASE
        WHEN s.idx_scan = 0 THEN 'NO INDEX SCANS — review filter columns'
        WHEN s.seq_scan > s.idx_scan THEN 'SEQ SCAN DOMINATES — potential missing index'
        ELSE 'OK'
    END                                         AS recommendation
FROM
    pg_stat_user_tables s
WHERE
    s.schemaname NOT IN ('pg_catalog', 'pg_toast', 'information_schema')
    AND s.seq_scan > 0
    AND pg_total_relation_size(s.relid) > 10 * 1024 * 1024  -- tables > 10 MB
ORDER BY
    s.seq_tup_read DESC
LIMIT 25;
