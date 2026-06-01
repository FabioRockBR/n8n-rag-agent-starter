# Ingestion — getting your documents into Qdrant

The agent can only answer from what you've indexed. This is the minimal embed-and-upsert loop: **chunk → embed → upsert**. Adapt the embedding model to whatever your LLM provider gives you.

## 1. Create the collection

Match the vector size to your embedding model (OpenAI `text-embedding-3-small` = 1536; Gemini `gemini-embedding` = 3072).

```bash
curl -X PUT "$QDRANT_URL/collections/knowledge_base" \
  -H 'Content-Type: application/json' \
  -d '{"vectors": {"size": 1536, "distance": "Cosine"}}'
```

## 2. Chunk + embed + upsert

```python
import os, uuid, requests
from openai import OpenAI

QDRANT = os.environ["QDRANT_URL"]
COLLECTION = os.environ.get("QDRANT_COLLECTION", "knowledge_base")
client = OpenAI()

def embed(text: str) -> list[float]:
    return client.embeddings.create(
        model="text-embedding-3-small", input=text
    ).data[0].embedding

def chunk(text: str, size: int = 800, overlap: int = 100):
    words = text.split()
    for i in range(0, len(words), size - overlap):
        yield " ".join(words[i : i + size])

def upsert(doc_text: str, source: str):
    points = []
    for piece in chunk(doc_text):
        points.append({
            "id": str(uuid.uuid4()),
            "vector": embed(piece),
            "payload": {"text": piece, "source": source},
        })
    requests.put(
        f"{QDRANT}/collections/{COLLECTION}/points",
        json={"points": points},
        timeout=60,
    ).raise_for_status()
    print(f"upserted {len(points)} chunks from {source}")

if __name__ == "__main__":
    import sys
    path = sys.argv[1]
    upsert(open(path, encoding="utf-8").read(), source=path)
```

```bash
pip install openai requests
python ingest.py ./my-handbook.txt
```

## 3. Verify retrieval

The *Search in Qdrant* node in the workflow posts to `/collections/knowledge_base/points/search` with the query embedding and returns the top matches in `payload.text`. Test it directly:

```bash
curl -X POST "$QDRANT_URL/collections/knowledge_base/points/search" \
  -H 'Content-Type: application/json' \
  -d '{"vector": [/* your query embedding */], "limit": 4, "with_payload": true}'
```

## Notes from production use

- **Store the source** in the payload — it lets the agent cite where an answer came from, which is the difference between "trust me" and "here's the manual section."
- **Overlap matters** — a 100-word overlap stops answers from being cut off at chunk boundaries.
- **Re-embed when you switch models** — vectors from different models are not comparable; a model swap means a full re-index.
