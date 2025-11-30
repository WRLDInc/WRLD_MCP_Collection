#!/bin/bash

# WRLD MCP Collection - Setup Script
# Configures Docker MCP Gateway with WRLD Inc's MCP servers

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo -e "${GREEN}=== WRLD MCP Collection Setup ===${NC}"
echo ""

# Check Docker is installed
if ! command -v docker &> /dev/null; then
    echo -e "${RED}Error: Docker is not installed${NC}"
    echo "Install Docker Desktop from https://docker.com/products/docker-desktop"
    exit 1
fi

# Check Docker MCP is available
if ! docker mcp version &> /dev/null; then
    echo -e "${RED}Error: Docker MCP Toolkit not available${NC}"
    echo "Update Docker Desktop to the latest version"
    exit 1
fi

echo -e "${GREEN}✓ Docker MCP Toolkit detected${NC}"

# Initialize catalog if needed
echo -e "${YELLOW}Initializing MCP catalog...${NC}"
docker mcp catalog init 2>/dev/null || true

# Define servers to enable
SERVERS=(
    "cloudflare-ai-gateway"
    "cloudflare-autorag"
    "cloudflare-browser-rendering"
    "cloudflare-container"
    "cloudflare-docs"
    "cloudflare-graphql"
    "cloudflare-radar"
    "cloudflare-workers-bindings"
    "cloudflare-workers-builds"
    "context7"
    "effect-mcp"
    "fetch"
    "firecrawl"
    "grafana"
    "hostinger-mcp-server"
    "mcp-api-gateway"
    "memory"
    "playwright"
    "sequentialthinking"
)

echo -e "${YELLOW}Enabling MCP servers...${NC}"

for server in "${SERVERS[@]}"; do
    if docker mcp server enable "$server" 2>/dev/null; then
        echo -e "  ${GREEN}✓${NC} $server"
    else
        echo -e "  ${YELLOW}○${NC} $server (already enabled or not found)"
    fi
done

# Copy config if exists
if [ -f "$REPO_DIR/docker-mcp/config.yaml" ]; then
    echo -e "${YELLOW}Applying server configurations...${NC}"
    # Apply firecrawl config
    docker mcp config write firecrawl.retry_max 3 2>/dev/null || true
    docker mcp config write firecrawl.retry_max_delay 15 2>/dev/null || true
    echo -e "${GREEN}✓ Configurations applied${NC}"
fi

echo ""
echo -e "${GREEN}=== Setup Complete ===${NC}"
echo ""
echo "Next steps:"
echo "  1. Configure secrets for servers that require them:"
echo "     docker mcp server ls"
echo ""
echo "  2. Configure Cloudflare OAuth (if using Cloudflare servers):"
echo "     docker mcp server configure cloudflare-ai-gateway"
echo ""
echo "  3. Add Firecrawl API key:"
echo "     docker mcp secret set firecrawl FIRECRAWL_API_KEY <your-key>"
echo ""
echo "  4. Connect your client:"
echo "     - Cursor: Add to ~/.cursor/mcp.json:"
echo '       {"mcpServers":{"MCP_DOCKER":{"command":"docker","args":["mcp","gateway","run"]}}}'
echo ""
echo "  5. Verify setup:"
echo "     docker mcp server ls"
