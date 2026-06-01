-- Audit log: one row per agent turn. The trail that makes the agent debuggable.
CREATE TABLE IF NOT EXISTS agent_log (
    id           BIGSERIAL PRIMARY KEY,
    chat_id      TEXT        NOT NULL,
    question     TEXT        NOT NULL,
    context      TEXT,                 -- retrieved chunks the answer was grounded in
    answer       TEXT,
    model        TEXT,
    latency_ms   INTEGER,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_agent_log_chat_id  ON agent_log (chat_id);
CREATE INDEX IF NOT EXISTS idx_agent_log_created  ON agent_log (created_at DESC);

-- n8n's Postgres chat-memory node manages its own table; no DDL needed here.
