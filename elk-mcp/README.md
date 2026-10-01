# Elasticsearch MCP — shared local server

One long-lived container that both **Claude Code** and **Codex** connect to over HTTP,
instead of every session spawning its own `docker run -i --rm ... stdio`.

```
Claude Code session ─┐
Claude Code session ─┼─→ http://localhost:9101/mcp ─→ [docker: elk-mcp] ─→ your ES cluster
Codex session       ─┘
```

Simpler than the sibling `atlassian-mcp` setup: the official Elastic image speaks
streamable-HTTP natively (`http` subcommand instead of `stdio`), so there is no
gateway and no auth proxy — same image, different subcommand, plus a published port.

## Files

| File | Purpose |
|---|---|
| `start.sh` | Starts/restarts the container and waits for the port |

Credentials are **not** in this repo. They live in `~/.elk-mcp.env` (chmod 600):

```
ES_URL=http://your-es-host:9200
ES_API_KEY=your-key
```

## Setup on a new machine

```sh
# create ~/.elk-mcp.env first (see above), then:
./start.sh
```

**Claude Code:**

```sh
claude mcp add --scope user --transport http elasticsearch-mcp-server http://localhost:9101/mcp
```

**Codex** — in `~/.codex/config.toml`:

```toml
[mcp_servers.elasticsearch]
url = "http://localhost:9101/mcp"
```

## Operating notes

- **`--restart unless-stopped` only applies once Docker Desktop is up.** If Docker
  Desktop doesn't launch at login, the server won't be there when a session opens.
- **`HTTP_ADDRESS=0.0.0.0:8080` is required.** The image defaults to `127.0.0.1:8080`,
  which is unreachable from outside the container — the published port would connect
  to nothing.
- **Upstream deprecation.** The server logs on every start:
  `This MCP server is deprecated and will only receive critical security updates
  going forward. It has been superseded by Elastic Agent Builder.`
  It works today; expect to migrate eventually. See https://ela.st/agent-builder-docs
- **Credentials rotate outside this repo.** Update `~/.elk-mcp.env`, then `./start.sh`.

## Troubleshooting

```sh
docker logs -f elk-mcp
./start.sh                 # recreate cleanly
```

An open port does **not** prove the server works. To verify the full chain including
ES connectivity:

```sh
curl -sS -N -X POST http://localhost:9101/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"list_indices","arguments":{"index_pattern":"*"}}}' \
  --max-time 40
```

A healthy result lists your indices. Auth/URL problems surface here, not at startup —
the container starts fine with completely wrong credentials.
