# Architecture — node by node

Seven nodes, one rule: **retrieve, reason, remember, record.** Here's what each node does and why it's there.

## The flow

| # | Node | Type | Role |
|---|---|---|---|
| 1 | Telegram Chat Trigger | `langchain.chatTrigger` | Entry point. Fires on each inbound message; carries `chatId` + text. |
| 2 | AI Agent | `langchain.agent` | The brain. Decides whether to retrieve, answer, or call a tool. |
| 3 | Chat Memory (Postgres) | `langchain.memoryPostgresChat` | Per-`chatId` conversation history, so follow-ups resolve. |
| 4 | Search in Qdrant | `httpRequest` | Semantic retrieval over your knowledge base. |
| 5 | Run Evolution Task | `httpRequest` | Optional **action** branch — the agent can *do* a thing, not just answer. |
| 6 | Log to Postgres | `postgres` | Writes the audit row: question, context, answer. |
| 7 | Reply to Telegram | `telegram` | Sends the grounded answer back to the user. |

## Design decisions

### Why memory lives in Postgres, not in the node
In-memory chat history dies on restart and doesn't survive horizontal scaling. Postgres-backed memory means the agent is **stateless to deploy but stateful to the user** — you can restart or scale n8n without amnesia. This is the single biggest difference between a demo bot and one you'd put in front of a customer.

### Why every turn is logged
The `agent_log` table is the audit trail. When a user says "the bot gave me a wrong answer," you don't guess — you read the row: the exact question, the exact chunks retrieved, the exact answer. In a regulated context this is non-negotiable; everywhere else it's just how you debug an agent without rerunning it blind.

### Why retrieval is an HTTP node, not a black-box integration
Posting directly to Qdrant's REST API keeps the retrieval step **transparent and portable**. You see the query, the filter, the limit. Swapping to Pinecone or pgvector is a one-node change, not a re-architecture.

### Why there's a tool branch
A pure Q&A agent answers questions. A useful one **takes actions** — books the slot, files the ticket, kicks off the job. The *Run Evolution Task* node is the seam where you bolt on those tools as sub-workflows. Remove it if you only need Q&A.

## Scaling notes

- **From one user to many:** the workflow is already per-`chatId`; memory and logs key on it. No change needed.
- **From hobby to customer-facing:** add rate limiting on the trigger, an error-handler workflow on the AI Agent node, and alerting on `agent_log` latency. The bones don't change.
- **Cost control:** cache embeddings of frequent queries; use a cheaper model for retrieval-only turns and reserve the strong model for synthesis.

---

*This is the same retrieve/reason/remember/record spine I use in production aviation-maintenance assistants — generalized here so it drops into any domain.*
