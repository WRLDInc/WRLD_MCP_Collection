# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

WRLD MCP Collection manages MCP server configurations for WRLD Inc using Docker MCP Gateway. Clone and run `./scripts/setup/install.sh` to configure all 19 servers.

## MCP Servers (19 enabled)

**Ready:** cloudflare-docs, context7, effect-mcp, fetch, memory, playwright, sequentialthinking

**Needs config:** firecrawl (secrets ✓, config partial), grafana, hostinger-mcp-server, mcp-api-gateway

**Needs OAuth:** cloudflare-ai-gateway, cloudflare-autorag, cloudflare-browser-rendering, cloudflare-container, cloudflare-graphql, cloudflare-radar, cloudflare-workers-bindings, cloudflare-workers-builds

## Commands

```bash
# Setup (after clone)
./scripts/setup/install.sh

# List servers
docker mcp server ls

# Configure server
docker mcp server configure <server-name>

# Add secret
docker mcp secret set <server-name> <KEY> <value>

# Enable/disable servers
docker mcp server enable <name>
docker mcp server disable <name>

# Browse catalog (310+ servers)
docker mcp catalog show docker-mcp
```

## Architecture

```
docker-mcp/           # Docker MCP Gateway config (deployed to ~/.docker/mcp/)
  ├── registry.yaml   # Enabled servers
  └── config.yaml     # Server settings
scripts/setup/        # Installation script
configs/              # Legacy templates (reference)
```

## Client Config

**Cursor** (`~/.cursor/mcp.json`):
```json
{"mcpServers":{"MCP_DOCKER":{"command":"docker","args":["mcp","gateway","run"]}}}
```

## Claude Code Plugins

Active: sugar, fullstack-starter-pack, n8n-workflow-designer, zapier-zap-builder, sow-generator, discovery-questionnaire
