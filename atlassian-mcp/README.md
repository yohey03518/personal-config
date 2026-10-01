# Atlassian MCP — shared local server

One long-lived local server that both **Claude Code** and **Codex** connect to over
HTTP, instead of each session forking its own MCP process.

```
Claude Code session ─┐
Claude Code session ─┼─→ http://localhost:9100/mcp ─→ [docker: atlassian-mcp]
Codex session       ─┘                                   supergateway (stateful)
                                                           └─ mcp-remote
                                                                └─ mcp.atlassian.com
```

`supergateway` exposes a stdio MCP server over streamable HTTP. `mcp-remote` handles
the Atlassian OAuth handshake. The container bakes both packages in, so restarts
don't hit npm.

## Files

| File | Purpose |
|---|---|
| `Dockerfile` | Image `atlassian-mcp:local` — `mcp-remote` + `supergateway` |
| `auth.sh` | One-time browser OAuth against Atlassian; writes `~/.mcp-auth` |
| `start.sh` | Builds if needed, then starts/restarts the container and waits for health |

## Setup on a new machine

Requires Docker Desktop and Node.

```sh
./auth.sh     # opens browser, approve, Ctrl-C when connected
./start.sh    # builds the image if missing, then runs it
```

Then point both clients at the endpoint:

**Claude Code** — run once, or add to `~/.claude.json` under `mcpServers`:

```sh
claude mcp add --scope user --transport http atlassian http://localhost:9100/mcp
```

```json
"atlassian": { "type": "http", "url": "http://localhost:9100/mcp" }
```

**Codex** — in `~/.codex/config.toml`:

```toml
[mcp_servers.atlassian]
url = "http://localhost:9100/mcp"
```

## Daily use

Nothing. The container carries `--restart unless-stopped`, so it comes back on its
own. New sessions just open a connection to something already running.

## Operating notes

- **`--restart unless-stopped` only applies once Docker Desktop is up.** If Docker
  Desktop doesn't launch at login, the server won't be there when you open a session.
  Enable that in Docker Desktop's settings.
- **`--stateful` matters.** Without it supergateway spawns a fresh `mcp-remote` per
  request, which defeats the entire point of this setup. Don't drop it from the
  Dockerfile's `CMD`.
- **Tokens live in `~/.mcp-auth`, outside this repo, and are never committed.** The
  container mounts that directory and writes refreshed tokens back to it, so
  credentials survive container restarts.
- **`mcp-remote` is pinned, and the version is a trap.** It stores tokens in a
  version-scoped directory whose name *lags the package version by one release* -
  package `0.1.38` writes to `~/.mcp-auth/mcp-remote-0.1.37/`. The `Dockerfile` and
  `auth.sh` must therefore pin the same **package** version; matching the directory
  name instead silently sends the container looking in an empty folder, where it
  gives up and tries to open a browser it does not have. Symptom: requests hang and
  `docker logs` shows `Please authorize this client by visiting:`.
  To bump: change `MCP_REMOTE_VERSION` in **both** files, rebuild, re-run `auth.sh`.

## Troubleshooting

```sh
docker logs -f atlassian-mcp          # what the server is doing
curl -sf localhost:9100/healthz       # supergateway alive (does NOT prove Atlassian auth)
./start.sh                            # recreate cleanly
```

`/healthz` only proves the gateway is listening; the `mcp-remote` child does not even
start until a client connects. To verify the full chain end to end:

```sh
curl -sS -N -X POST http://localhost:9100/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"probe","version":"1"}}}' \
  --max-time 45 | grep -v keepalive
```

A healthy result returns `serverInfo` naming `atlassian-mcp-server`.

- **Auth failures / 401s** — the grant was invalidated. Re-run `./auth.sh`, then
  `docker restart atlassian-mcp`.
- **Port 9100 taken** — change `PORT` in `start.sh`, the `--port`/`EXPOSE` in the
  `Dockerfile`, and both client configs. They must all agree.
- **Changed the Dockerfile** — `start.sh` only builds when the image is *absent*.
  Force a rebuild: `docker build -t atlassian-mcp:local .`
