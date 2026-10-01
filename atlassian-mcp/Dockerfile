FROM node:22-alpine

# Pinned, NOT @latest: mcp-remote stores OAuth tokens in a version-scoped
# directory. If this drifts from the version auth.sh runs on the host, the
# container finds no tokens and tries to open a browser it does not have.
# TRAP: the directory name lags the package version by one release - package
# 0.1.38 writes to ~/.mcp-auth/mcp-remote-0.1.37/. Match the PACKAGE version
# here to auth.sh, never the directory name. Bump both together, then re-auth.
ARG MCP_REMOTE_VERSION=0.1.38
ARG SUPERGATEWAY_VERSION=3.4.3

# Baked in so container restarts don't hit npm.
RUN npm install -g "mcp-remote@${MCP_REMOTE_VERSION}" "supergateway@${SUPERGATEWAY_VERSION}"

# mcp-remote reads/writes OAuth tokens here; we mount the host's ~/.mcp-auth over it.
ENV MCP_REMOTE_CONFIG_DIR=/home/node/.mcp-auth

EXPOSE 9100

# --stateful keeps ONE long-lived mcp-remote child process across all requests.
# Without it supergateway spawns a fresh server per request, which would re-do
# the whole point of this setup.
CMD ["sh", "-c", "supergateway \
  --stdio 'mcp-remote https://mcp.atlassian.com/v1/mcp/authv2' \
  --outputTransport streamableHttp \
  --stateful \
  --sessionTimeout 3600000 \
  --streamableHttpPath /mcp \
  --healthEndpoint /healthz \
  --port 9100"]
