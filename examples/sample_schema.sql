-- sample_schema.sql
-- A minimal schema for testing the audit SQL scripts locally.
-- Creates tables with a mix of used, unused, redundant, and constraint-backed indexes.

CREATE SCHEMA IF NOT EXISTS audit_example;
SET search_path = audit_example;

-- Enable pg_stat_statements if not already enabled
-- CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

--------------------------------------------------------------------------------
-- Users table
--------------------------------------------------------------------------------
CREATE TABLE users (
    id          BIGSERIAL PRIMARY KEY,
    email       TEXT        NOT NULL,
    username    TEXT        NOT NULL,
    status      TEXT        NOT NULL DEFAULT 'active',
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT users_email_key UNIQUE (email)
);

-- Active index: used for login lookups
CREATE INDEX index_users_on_username ON users (username);

-- Low-cardinality index (rarely helps the planner)
CREATE INDEX index_users_on_status ON users (status);

-- Redundant: email is already covered by the unique constraint above
CREATE INDEX index_users_on_email ON users (email);

-- Unused: created_at range queries happen on the orders table, not here
CREATE INDEX index_users_on_created_at ON users (created_at);

--------------------------------------------------------------------------------
-- Orders table
--------------------------------------------------------------------------------
CREATE TABLE orders (
    id          BIGSERIAL PRIMARY KEY,
    user_id     BIGINT      NOT NULL REFERENCES users (id),
    status      TEXT        NOT NULL DEFAULT 'pending',
    total_cents INTEGER     NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Active: FK support and join performance
CREATE INDEX index_orders_on_user_id ON orders (user_id);

-- Active: used for dashboard time-range queries
CREATE INDEX index_orders_on_created_at ON orders (created_at);

-- Composite: covers status + created_at for filtered time-range queries
CREATE INDEX index_orders_on_status_created_at ON orders (status, created_at);

-- Redundant with the composite above for queries that only filter on status
CREATE INDEX index_orders_on_status ON orders (status);

--------------------------------------------------------------------------------
-- Events table (high-write, partitioned by range)
--------------------------------------------------------------------------------
CREATE TABLE events (
    id          BIGSERIAL,
    user_id     BIGINT      NOT NULL,
    event_type  TEXT        NOT NULL,
    payload     JSONB,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (id, occurred_at)
) PARTITION BY RANGE (occurred_at);

CREATE TABLE events_2024_q1 PARTITION OF events
    FOR VALUES FROM ('2024-01-01') TO ('2024-04-01');

CREATE TABLE events_2024_q2 PARTITION OF events
    FOR VALUES FROM ('2024-04-01') TO ('2024-07-01');

CREATE TABLE events_2024_q3 PARTITION OF events
    FOR VALUES FROM ('2024-07-01') TO ('2024-10-01');

-- Index exists on q1 and q2 but is MISSING on q3 — intentional gap for testing partition_usage.sql
CREATE INDEX index_events_2024_q1_on_user_id ON events_2024_q1 (user_id);
CREATE INDEX index_events_2024_q2_on_user_id ON events_2024_q2 (user_id);
-- Intentionally omitted: CREATE INDEX index_events_2024_q3_on_user_id ON events_2024_q3 (user_id);

CREATE INDEX index_events_2024_q1_on_event_type ON events_2024_q1 (event_type);
CREATE INDEX index_events_2024_q2_on_event_type ON events_2024_q2 (event_type);
CREATE INDEX index_events_2024_q3_on_event_type ON events_2024_q3 (event_type);

--------------------------------------------------------------------------------
-- Seed minimal data so usage stats are non-zero after queries
--------------------------------------------------------------------------------
INSERT INTO users (email, username, status)
SELECT
    'user' || g || '@example.com',
    'user' || g,
    CASE WHEN g % 10 = 0 THEN 'inactive' ELSE 'active' END
FROM generate_series(1, 1000) g;

INSERT INTO orders (user_id, status, total_cents, created_at)
SELECT
    (random() * 999 + 1)::bigint,
    CASE (random() * 3)::int
        WHEN 0 THEN 'pending'
        WHEN 1 THEN 'completed'
        ELSE 'cancelled'
    END,
    (random() * 10000)::int,
    now() - (random() * interval '365 days')
FROM generate_series(1, 10000);

INSERT INTO events (user_id, event_type, occurred_at)
SELECT
    (random() * 999 + 1)::bigint,
    CASE (random() * 2)::int
        WHEN 0 THEN 'page_view'
        WHEN 1 THEN 'click'
        ELSE 'purchase'
    END,
    '2024-01-01'::timestamptz + (random() * interval '270 days')
FROM generate_series(1, 50000);

ANALYZE;
