#!/bin/sh
# One-time (or re-)authentication against Atlassian's OAuth flow.
# Must run on the HOST, not in the container: it opens a browser and needs the
# localhost callback. Tokens land in ~/.mcp-auth, which start.sh mounts in.
# Approve in the browser, then Ctrl-C once it reports a connection.
# Version MUST match MCP_REMOTE_VERSION in the Dockerfile - tokens are written to
# ~/.mcp-auth/mcp-remote-<version>, so a mismatch means the container sees no tokens.
MCP_REMOTE_VERSION=0.1.38

exec npx -y "mcp-remote@${MCP_REMOTE_VERSION}" https://mcp.atlassian.com/v1/mcp/authv2
