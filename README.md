# n8n RAG Agent Starter

> A production-shaped retrieval-augmented AI agent in n8n — Telegram in, Qdrant-backed answers out, with persistent memory and an audit log. Clone it, point it at your own knowledge base, and ship.

[![n8n](https://img.shields.io/badge/n8n-AI_Agent-EA4B71?style=flat&logo=n8n&logoColor=white)](https://n8n.io)
[![Qdrant](https://img.shields.io/badge/Qdrant-Vector_DB-DC244C?style=flat)](https://qdrant.tech)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Memory_%2B_Audit-4169E1?style=flat&logo=postgresql&logoColor=white)](https://postgresql.org)
[![Telegram](https://img.shields.io/badge/Telegram-Interface-26A5E4?style=flat&logo=telegram&logoColor=white)](https://core.telegram.org/bots)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat)](LICENSE)

---

## The litmus test

Most "RAG chatbot" tutorials stop at *retrieve → answer*. That's a demo. In the real world the agent also has to **remember the conversation**, **call a tool** when retrieval isn't enough, and **leave a trail** of what it did so you can debug and trust it.

This starter ships all four in one importable workflow:

1. **Retrieve** — semantic search over a Qdrant collection
2. **Reason** — an n8n AI Agent node that decides when to search vs. when to act
3. **Remember** — per-chat conversation memory in Postgres
4. **Record** — every turn logged to Postgres for audit and analytics

If you can answer a question from your own documents *and find the row that proves how the answer was produced*, it's working.

## How you'll know it's working

- You send a Telegram message; you get an answer grounded in **your** documents, not the model's training data.
- Ask a follow-up with a pronoun ("and what about *its* torque value?") — it resolves, because memory is wired.
- Open Postgres and see one `agent_log` row per turn: the question, the retrieved context, the answer.

## Architecture

```
  Telegram ──▶ Chat Trigger
                   │
                   ▼
             ┌───────────┐      semantic search
             │ AI Agent  │ ───────────────────────▶ Qdrant  (your knowledge base)
             │ (router)  │
             │           │ ───────────────────────▶ Tool / HTTP task  (optional action)
             └─────┬─────┘
                   │  reads + writes
                   ▼
        Postgres ◀─┴─▶  • chat memory (per-conversation context)
                        • agent_log (audit trail: Q, context, A)
                   │
                   ▼
             Reply to Telegram
```

7 nodes, no custom code required to run. Swap Telegram for any chat trigger; swap Qdrant for Pinecone/pgvector with one node change.

## What you'll learn / what this ships

- How to wire the n8n **AI Agent** node with a vector store as a retrieval tool
- A **memory** pattern that survives restarts (Postgres, not in-RAM)
- An **audit-log** pattern that makes an agent debuggable in production
- A **tool-call** branch so the agent can *do* things, not just answer
- Clean separation of credentials from logic so the workflow is shareable

## Prerequisites

| Need | Why | Free option |
|---|---|---|
| n8n (self-hosted or cloud) | Runs the workflow | Self-hosted Community Edition — free, unlimited executions |
| Qdrant | Vector store for retrieval | Qdrant Cloud free tier, or `docker run qdrant/qdrant` |
| PostgreSQL | Chat memory + audit log | Any Postgres 14+ |
| An LLM API key | Powers the AI Agent | OpenAI / Gemini / Anthropic |
| A Telegram bot token | The chat interface | Free via [@BotFather](https://t.me/botfather) |

## Quick start

1. **Import the workflow** — in n8n: *Workflows → Import from File →* `workflow/rag-agent.starter.json`.
2. **Create credentials** in n8n (Settings → Credentials): your Postgres account, Telegram account, and LLM account. Then open each node flagged `REPLACE_WITH_YOUR_CREDENTIAL_ID` and select the credential you just made.
3. **Seed a Qdrant collection** named `knowledge_base` (or rename in the *Search in Qdrant* node). See [`docs/INGESTION.md`](docs/INGESTION.md) for a minimal embed-and-upsert script.
4. **Create the audit table** — run the SQL in [`docs/SCHEMA.sql`](docs/SCHEMA.sql).
5. **Set your env** — copy `.env.example` to `.env` and fill it in (see below).
6. **Activate** the workflow and message your bot.

### Environment variables

```bash
QDRANT_URL=http://localhost:6333         # your Qdrant endpoint
QDRANT_COLLECTION=knowledge_base         # collection the agent searches
OPENAI_API_KEY=sk-...                    # or GEMINI_API_KEY / ANTHROPIC_API_KEY
TELEGRAM_BOT_TOKEN=123456:ABC-...        # from @BotFather
POSTGRES_DSN=postgresql://user:pass@localhost:5432/agent
```

## Repo layout

```
workflow/
  rag-agent.starter.json   # the importable n8n workflow (7 nodes, sanitized)
docs/
  INGESTION.md             # how to embed + upsert your documents into Qdrant
  SCHEMA.sql               # the agent_log audit table
  ARCHITECTURE.md          # node-by-node walkthrough + design decisions
.env.example               # every variable you need to set
LICENSE                    # MIT
```

## Why this is built the way it is

This workflow follows one rule borrowed from a regulated-industry background: **an automated system you can't audit is one you can't trust.** That's why every turn is logged and memory is durable rather than in-process. The same pattern scales from a hobby bot to a customer-facing assistant — you change the knowledge base and the credentials, not the architecture.

For the full node-by-node reasoning, see [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Extending it

- **Swap the vector store** — replace the *Search in Qdrant* HTTP node with a Pinecone or pgvector query.
- **Add tools** — give the AI Agent more sub-workflows (calendar, CRM, web search) to turn Q&A into action.
- **Swap the interface** — Telegram → web chat, WhatsApp, Slack: only the trigger and reply nodes change.

## License + attribution

MIT © 2026 Fabio Silva. Use it, fork it, ship it. Attribution appreciated, not required.

---

*Built by [Fabio Silva](https://github.com/FabioRockBR) — AI automation & systems engineering. Available for freelance n8n / RAG / AI-agent work: [aerotechsupport.net](https://aerotechsupport.net).*
