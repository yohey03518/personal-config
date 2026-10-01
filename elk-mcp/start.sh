#!/bin/sh
# Start (or restart) the single shared Elasticsearch MCP server on http://localhost:9101/mcp
#
# The image supports streamable-HTTP natively, so unlike the Atlassian setup there is
# no gateway or auth proxy - this is just the official image with a different subcommand.
set -e

ENV_FILE="$HOME/.elk-mcp.env"
PORT=9101
IMAGE=docker.elastic.co/mcp/elasticsearch

if [ ! -f "$ENV_FILE" ]; then
  cat >&2 <<MSG
ERROR: $ENV_FILE not found.

Credentials are deliberately kept OUT of this repo. Create it with:

  ES_URL=http://your-es-host:9200
  ES_API_KEY=your-key

then re-run this script.
MSG
  exit 1
fi

docker rm -f elk-mcp 2>/dev/null || true

docker run -d \
  --name elk-mcp \
  --restart unless-stopped \
  --env-file "$ENV_FILE" \
  -e HTTP_ADDRESS=0.0.0.0:8080 \
  -p "$PORT:8080" \
  "$IMAGE" http

echo "waiting for the server to accept connections..."
i=0
while [ "$i" -lt 30 ]; do
  if nc -z localhost "$PORT" 2>/dev/null; then
    echo "elk-mcp is up at http://localhost:$PORT/mcp"
    exit 0
  fi
  i=$((i + 1))
  sleep 1
done

echo "did not come up in 30s; check: docker logs elk-mcp" >&2
exit 1
