-- partition_usage.sql
-- Lists indexes across partitioned tables and their child partitions.
-- Helps identify missing or inconsistent index coverage across partitions.

-- Part 1: Indexes on partitioned parent tables
SELECT
    n.nspname                                   AS schema_name,
    p.relname                                   AS parent_table,
    i.relname                                   AS index_name,
    am.amname                                   AS index_type,
    ix.indisunique                              AS is_unique,
    ix.indisvalid                               AS is_valid,
    pg_get_indexdef(ix.indexrelid)              AS index_definition
FROM
    pg_index       ix
    JOIN pg_class  p  ON p.oid  = ix.indrelid
    JOIN pg_class  i  ON i.oid  = ix.indexrelid
    JOIN pg_am     am ON am.oid = i.relam
    JOIN pg_namespace n ON n.oid = p.relnamespace
WHERE
    p.relkind = 'p'  -- partitioned table
    AND n.nspname NOT IN ('pg_catalog', 'pg_toast', 'information_schema')
ORDER BY
    schema_name, parent_table, index_name;

-- Part 2: Indexes per partition child, with size and usage stats
SELECT
    n.nspname                                           AS schema_name,
    parent.relname                                      AS parent_table,
    child.relname                                       AS partition_name,
    i.relname                                           AS index_name,
    am.amname                                           AS index_type,
    ix.indisvalid                                       AS is_valid,
    pg_size_pretty(pg_relation_size(i.oid))             AS index_size,
    COALESCE(s.idx_scan, 0)                             AS index_scans
FROM
    pg_inherits
    JOIN pg_class  child  ON child.oid  = pg_inherits.inhrelid
    JOIN pg_class  parent ON parent.oid = pg_inherits.inhparent
    JOIN pg_namespace n   ON n.oid      = child.relnamespace
    JOIN pg_index  ix     ON ix.indrelid = child.oid
    JOIN pg_class  i      ON i.oid       = ix.indexrelid
    JOIN pg_am     am     ON am.oid      = i.relam
    LEFT JOIN pg_stat_user_indexes s ON s.indexrelid = ix.indexrelid
WHERE
    parent.relkind = 'p'
    AND n.nspname NOT IN ('pg_catalog', 'pg_toast', 'information_schema')
ORDER BY
    schema_name, parent_table, partition_name, index_name;

-- Part 3: Partitions missing indexes that exist on sibling partitions
WITH partition_index_coverage AS (
    SELECT
        parent.relname          AS parent_table,
        child.relname           AS partition_name,
        -- Normalize index definition by stripping the partition-specific name
        regexp_replace(
            pg_get_indexdef(ix.indexrelid),
            'INDEX \S+',
            'INDEX <name>'
        )                       AS normalized_definition
    FROM
        pg_inherits
        JOIN pg_class  child  ON child.oid  = pg_inherits.inhrelid
        JOIN pg_class  parent ON parent.oid = pg_inherits.inhparent
        JOIN pg_index  ix     ON ix.indrelid = child.oid
    WHERE
        parent.relkind = 'p'
),
all_partitions AS (
    SELECT DISTINCT
        parent.relname  AS parent_table,
        child.relname   AS partition_name
    FROM pg_inherits
    JOIN pg_class child  ON child.oid  = pg_inherits.inhrelid
    JOIN pg_class parent ON parent.oid = pg_inherits.inhparent
    WHERE parent.relkind = 'p'
),
all_index_defs AS (
    SELECT DISTINCT parent_table, normalized_definition
    FROM partition_index_coverage
)
SELECT
    ap.parent_table,
    ap.partition_name,
    aid.normalized_definition AS missing_index_definition
FROM
    all_partitions ap
    CROSS JOIN all_index_defs aid
WHERE
    ap.parent_table = aid.parent_table
    AND NOT EXISTS (
        SELECT 1 FROM partition_index_coverage pic
        WHERE pic.parent_table       = ap.parent_table
          AND pic.partition_name     = ap.partition_name
          AND pic.normalized_definition = aid.normalized_definition
    )
ORDER BY
    parent_table, partition_name;
