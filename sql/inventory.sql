-- inventory.sql
-- Full index inventory: name, table, columns, type, size, uniqueness, and validity.
-- Run against the target database as a read-only user with access to pg_catalog.

SELECT
    n.nspname                                        AS schema_name,
    t.relname                                        AS table_name,
    i.relname                                        AS index_name,
    am.amname                                        AS index_type,
    ix.indisunique                                   AS is_unique,
    ix.indisprimary                                  AS is_primary,
    ix.indisvalid                                    AS is_valid,
    ix.indisready                                    AS is_ready,
    pg_size_pretty(pg_relation_size(i.oid))          AS index_size,
    pg_relation_size(i.oid)                          AS index_size_bytes,
    array_to_string(
        array_agg(
            a.attname ORDER BY array_position(ix.indkey, a.attnum)
        ),
        ', '
    )                                                AS columns,
    pg_get_indexdef(ix.indexrelid)                   AS index_definition
FROM
    pg_index        ix
    JOIN pg_class   t  ON t.oid  = ix.indrelid
    JOIN pg_class   i  ON i.oid  = ix.indexrelid
    JOIN pg_am      am ON am.oid = i.relam
    JOIN pg_namespace n ON n.oid = t.relnamespace
    LEFT JOIN pg_attribute a
        ON a.attrelid = t.oid
        AND a.attnum  = ANY(ix.indkey)
        AND a.attnum  > 0
WHERE
    n.nspname NOT IN ('pg_catalog', 'pg_toast', 'information_schema')
    AND t.relkind = 'r'  -- regular tables only (exclude partitioned parents if desired)
GROUP BY
    n.nspname,
    t.relname,
    i.relname,
    am.amname,
    ix.indisunique,
    ix.indisprimary,
    ix.indisvalid,
    ix.indisready,
    i.oid,
    ix.indexrelid
ORDER BY
    index_size_bytes DESC,
    schema_name,
    table_name,
    index_name;
