#!/bin/sh
# Start (or restart) the single shared Atlassian MCP server on http://localhost:9100/mcp
# Builds the image first if it is missing (e.g. on a fresh machine).
set -e

DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
IMAGE=atlassian-mcp:local
PORT=9100

if [ -z "$(docker images -q "$IMAGE" 2>/dev/null)" ]; then
  echo "image $IMAGE not found, building..."
  docker build -t "$IMAGE" "$DIR"
fi

if [ ! -d "$HOME/.mcp-auth" ]; then
  echo "ERROR: ~/.mcp-auth does not exist - run ./auth.sh first." >&2
  exit 1
fi

docker rm -f atlassian-mcp 2>/dev/null || true

docker run -d \
  --name atlassian-mcp \
  --restart unless-stopped \
  -p "$PORT:$PORT" \
  -v "$HOME/.mcp-auth:/home/node/.mcp-auth" \
  "$IMAGE"

echo "waiting for health..."
i=0
while [ "$i" -lt 30 ]; do
  if curl -sf "http://localhost:$PORT/healthz" >/dev/null 2>&1; then
    echo "atlassian-mcp is up at http://localhost:$PORT/mcp"
    exit 0
  fi
  i=$((i + 1))
  sleep 1
done

echo "did not become healthy in 30s; check: docker logs atlassian-mcp" >&2
exit 1
