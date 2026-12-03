-- constraint_checks.sql
-- Maps indexes to the constraints they back (primary keys, unique constraints, foreign keys).
-- Do NOT drop any index that appears in this output without first handling the constraint.

-- Primary key and unique constraint indexes
SELECT
    n.nspname                   AS schema_name,
    t.relname                   AS table_name,
    i.relname                   AS index_name,
    c.conname                   AS constraint_name,
    CASE c.contype
        WHEN 'p' THEN 'PRIMARY KEY'
        WHEN 'u' THEN 'UNIQUE'
        WHEN 'x' THEN 'EXCLUSION'
        ELSE c.contype::text
    END                         AS constraint_type,
    pg_get_constraintdef(c.oid) AS constraint_definition
FROM
    pg_constraint  c
    JOIN pg_class  t  ON t.oid  = c.conrelid
    JOIN pg_class  i  ON i.oid  = c.conindid
    JOIN pg_namespace n ON n.oid = t.relnamespace
WHERE
    c.contype IN ('p', 'u', 'x')
    AND n.nspname NOT IN ('pg_catalog', 'pg_toast', 'information_schema')

UNION ALL

-- Foreign key constraints and the indexes that support them on the referencing side
SELECT
    n.nspname                        AS schema_name,
    t.relname                        AS table_name,
    i.relname                        AS index_name,
    c.conname                        AS constraint_name,
    'FOREIGN KEY (supporting)'       AS constraint_type,
    pg_get_constraintdef(c.oid)      AS constraint_definition
FROM
    pg_constraint  c
    JOIN pg_class  t   ON t.oid = c.conrelid
    JOIN pg_namespace n ON n.oid = t.relnamespace
    -- Find indexes whose leading columns match the FK columns
    JOIN pg_index  ix  ON ix.indrelid = c.conrelid
    JOIN pg_class  i   ON i.oid = ix.indexrelid
WHERE
    c.contype = 'f'
    AND n.nspname NOT IN ('pg_catalog', 'pg_toast', 'information_schema')
    -- Index must cover the FK columns (leading subset match)
    AND (c.conkey <@ ix.indkey::smallint[])

ORDER BY
    schema_name,
    table_name,
    constraint_type,
    constraint_name;
