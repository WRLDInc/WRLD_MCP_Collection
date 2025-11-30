# WRLD MCP Collection

MCP server configurations for WRLD Inc development environments using Docker MCP Gateway.

## Quick Start

### Prerequisites

- [Docker Desktop](https://docker.com/products/docker-desktop) (latest version with MCP Toolkit)

### Installation

```bash
git clone https://github.com/WRLDInc/WRLD_MCP_Collection.git
cd WRLD_MCP_Collection
./scripts/setup/install.sh
```

### Connect Your Client

**Cursor** - Add to `~/.cursor/mcp.json`:
```json
{"mcpServers":{"MCP_DOCKER":{"command":"docker","args":["mcp","gateway","run"]}}}
```

**Claude Code** - Uses the same Docker MCP Gateway automatically.

## Included MCP Servers (19)

### Ready to Use
| Server | Description |
|--------|-------------|
| cloudflare-docs | Cloudflare documentation |
| context7 | Code documentation lookup |
| effect-mcp | Effect TypeScript tooling |
| fetch | URL fetching |
| memory | Knowledge graph memory |
| playwright | Browser automation |
| sequentialthinking | Structured problem-solving |

### Requires Secrets/OAuth
| Server | Description | Setup |
|--------|-------------|-------|
| firecrawl | Web scraping | `docker mcp secret set firecrawl FIRECRAWL_API_KEY <key>` |
| grafana | Monitoring | `docker mcp server configure grafana` |
| hostinger-mcp-server | Hostinger services | `docker mcp server configure hostinger-mcp-server` |
| mcp-api-gateway | API gateway | `docker mcp server configure mcp-api-gateway` |
| cloudflare-* (8 servers) | Cloudflare services | `docker mcp server configure <server-name>` (OAuth) |

## Commands

```bash
# List servers and status
docker mcp server ls

# Configure a server
docker mcp server configure <server-name>

# Add a secret
docker mcp secret set <server-name> <KEY> <value>

# Browse 310+ available servers
docker mcp catalog show docker-mcp

# Add more servers
docker mcp server enable <server-name>

# Remove a server
docker mcp server disable <server-name>
```

## Project Structure

```
WRLD_MCP_Collection/
├── docker-mcp/
│   ├── registry.yaml    # Enabled servers list
│   └── config.yaml      # Server configurations
├── scripts/
│   └── setup/
│       └── install.sh   # One-command setup
├── configs/             # Legacy config templates
└── secrets/             # 1Password docs (gitignored)
```

## Cloudflare Servers

The 9 Cloudflare MCP servers require OAuth authentication:

```bash
# Authenticate with Cloudflare (opens browser)
docker mcp server configure cloudflare-ai-gateway
```

Once authenticated, all Cloudflare servers share the OAuth token.

| Server | Capabilities |
|--------|-------------|
| cloudflare-ai-gateway | AI Gateway logs and analytics |
| cloudflare-autorag | AutoRAG document search |
| cloudflare-browser-rendering | Web to markdown conversion |
| cloudflare-container | Sandbox dev environments |
| cloudflare-docs | Documentation access |
| cloudflare-graphql | Analytics via GraphQL |
| cloudflare-radar | Internet traffic insights |
| cloudflare-workers-bindings | Workers storage/AI bindings |
| cloudflare-workers-builds | Workers build management |

## License

Copyright 2025 WRLD Inc. All rights reserved.
