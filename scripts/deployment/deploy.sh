#!/bin/bash

# WRLD MCP Server Deployment Script
# Supports Ubuntu 22.04, 24.04, and Debian 12

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default values
ENVIRONMENT="production"
HOST=""
SERVICE="all"
ACTION="deploy"
DRY_RUN=false

# Function to display usage
usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Deploy MCP servers to remote hosts

OPTIONS:
    -h, --host          Remote host IP or hostname (required)
    -e, --env           Environment (development|staging|production) [default: production]
    -s, --service       Service to deploy (all|github|figma|puppeteer|context7|atlassian|grafana) [default: all]
    -a, --action        Action to perform (deploy|update|restart|stop|status) [default: deploy]
    -d, --dry-run       Perform a dry run without making changes
    --help              Display this help message

EXAMPLES:
    Deploy all services to production:
        $0 --host 192.168.1.100 --env production

    Deploy only GitHub MCP server:
        $0 --host server.example.com --service github

    Check status of all services:
        $0 --host 192.168.1.100 --action status

EOF
    exit 1
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--host)
            HOST="$2"
            shift 2
            ;;
        -e|--env)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -s|--service)
            SERVICE="$2"
            shift 2
            ;;
        -a|--action)
            ACTION="$2"
            shift 2
            ;;
        -d|--dry-run)
            DRY_RUN=true
            shift
            ;;
        --help)
            usage
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            usage
            ;;
    esac
done

# Validate required arguments
if [[ -z "$HOST" ]]; then
    echo -e "${RED}Error: Host is required${NC}"
    usage
fi

# Function to check if host is reachable
check_host() {
    echo -e "${YELLOW}Checking connectivity to $HOST...${NC}"
    if ping -c 1 -W 2 "$HOST" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Host is reachable${NC}"
    else
        echo -e "${RED}✗ Host is not reachable${NC}"
        exit 1
    fi
}

# Function to detect OS version
detect_os() {
    echo -e "${YELLOW}Detecting OS version on $HOST...${NC}"
    OS_INFO=$(ssh -o ConnectTimeout=10 "$HOST" "cat /etc/os-release" 2>/dev/null)
    
    if echo "$OS_INFO" | grep -q "Ubuntu 24"; then
        OS_VERSION="ubuntu24"
        echo -e "${GREEN}✓ Detected Ubuntu 24.04${NC}"
    elif echo "$OS_INFO" | grep -q "Ubuntu 22"; then
        OS_VERSION="ubuntu22"
        echo -e "${GREEN}✓ Detected Ubuntu 22.04${NC}"
    elif echo "$OS_INFO" | grep -q "Debian GNU/Linux 12"; then
        OS_VERSION="debian12"
        echo -e "${GREEN}✓ Detected Debian 12${NC}"
    else
        echo -e "${RED}✗ Unsupported OS version${NC}"
        exit 1
    fi
}

# Function to install Docker if not present
install_docker() {
    echo -e "${YELLOW}Checking Docker installation...${NC}"
    
    if ssh "$HOST" "command -v docker" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Docker is already installed${NC}"
    else
        echo -e "${YELLOW}Installing Docker...${NC}"
        
        if [[ "$DRY_RUN" == true ]]; then
            echo -e "${YELLOW}[DRY RUN] Would install Docker${NC}"
            return
        fi
        
        case $OS_VERSION in
            ubuntu*)
                ssh "$HOST" << 'EOF'
                    sudo apt-get update
                    sudo apt-get install -y ca-certificates curl gnupg
                    sudo install -m 0755 -d /etc/apt/keyrings
                    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
                    sudo chmod a+r /etc/apt/keyrings/docker.gpg
                    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
                    sudo apt-get update
                    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
                    sudo systemctl enable docker
                    sudo systemctl start docker
EOF
                ;;
            debian12)
                ssh "$HOST" << 'EOF'
                    sudo apt-get update
                    sudo apt-get install -y ca-certificates curl gnupg
                    sudo install -m 0755 -d /etc/apt/keyrings
                    curl -fsSL https://download.docker.com/linux/debian/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
                    sudo chmod a+r /etc/apt/keyrings/docker.gpg
                    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
                    sudo apt-get update
                    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
                    sudo systemctl enable docker
                    sudo systemctl start docker
EOF
                ;;
        esac
        
        echo -e "${GREEN}✓ Docker installed successfully${NC}"
    fi
}

# Function to install 1Password CLI
install_op_cli() {
    echo -e "${YELLOW}Checking 1Password CLI installation...${NC}"
    
    if ssh "$HOST" "command -v op" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ 1Password CLI is already installed${NC}"
    else
        echo -e "${YELLOW}Installing 1Password CLI...${NC}"
        
        if [[ "$DRY_RUN" == true ]]; then
            echo -e "${YELLOW}[DRY RUN] Would install 1Password CLI${NC}"
            return
        fi
        
        ssh "$HOST" << 'EOF'
            curl -sS https://downloads.1password.com/linux/keys/1password.asc | sudo gpg --dearmor --output /usr/share/keyrings/1password-archive-keyring.gpg
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/$(dpkg --print-architecture) stable main" | sudo tee /etc/apt/sources.list.d/1password.list
            sudo mkdir -p /etc/debsig/policies/AC2D62742012EA22/
            curl -sS https://downloads.1password.com/linux/debian/debsig/1password.pol | sudo tee /etc/debsig/policies/AC2D62742012EA22/1password.pol
            sudo mkdir -p /usr/share/debsig/keyrings/AC2D62742012EA22
            curl -sS https://downloads.1password.com/linux/keys/1password.asc | sudo gpg --dearmor --output /usr/share/debsig/keyrings/AC2D62742012EA22/debsig.gpg
            sudo apt update && sudo apt install -y 1password-cli
EOF
        
        echo -e "${GREEN}✓ 1Password CLI installed successfully${NC}"
    fi
}

# Function to copy configuration files
copy_configs() {
    echo -e "${YELLOW}Copying configuration files to $HOST...${NC}"
    
    if [[ "$DRY_RUN" == true ]]; then
        echo -e "${YELLOW}[DRY RUN] Would copy configuration files${NC}"
        return
    fi
    
    # Create directory structure on remote host
    ssh "$HOST" "sudo mkdir -p /opt/mcp-servers/{configs,scripts,secrets}"
    
    # Copy configuration files
    if [[ "$SERVICE" == "all" ]]; then
        scp -r configs/* "$HOST:/tmp/"
        ssh "$HOST" "sudo mv /tmp/{github,figma,puppeteer,context7,atlassian,grafana} /opt/mcp-servers/configs/"
    else
        scp -r "configs/$SERVICE" "$HOST:/tmp/"
        ssh "$HOST" "sudo mv /tmp/$SERVICE /opt/mcp-servers/configs/"
    fi
    
    echo -e "${GREEN}✓ Configuration files copied${NC}"
}

# Function to create Docker Compose file
create_docker_compose() {
    echo -e "${YELLOW}Creating Docker Compose configuration...${NC}"
    
    if [[ "$DRY_RUN" == true ]]; then
        echo -e "${YELLOW}[DRY RUN] Would create Docker Compose file${NC}"
        return
    fi
    
    # Create Docker Compose file on remote host
    ssh "$HOST" "cat > /tmp/docker-compose.yml" << 'EOF'
version: '3.8'

services:
EOF
    
    # Add services based on selection
    if [[ "$SERVICE" == "all" ]] || [[ "$SERVICE" == "github" ]]; then
        ssh "$HOST" "cat >> /tmp/docker-compose.yml" << 'EOF'
  github-mcp:
    image: ghcr.io/github/github-mcp-server:latest
    container_name: github-mcp
    restart: unless-stopped
    ports:
      - "3001:3001"
    volumes:
      - /opt/mcp-servers/configs/github:/config
    environment:
      - CONFIG_PATH=/config/config.json
      - NODE_ENV=production
    networks:
      - mcp-network

EOF
    fi
    
    if [[ "$SERVICE" == "all" ]] || [[ "$SERVICE" == "figma" ]]; then
        ssh "$HOST" "cat >> /tmp/docker-compose.yml" << 'EOF'
  figma-mcp:
    image: wrld/figma-mcp-server:latest
    container_name: figma-mcp
    restart: unless-stopped
    ports:
      - "3002:3002"
    volumes:
      - /opt/mcp-servers/configs/figma:/config
    environment:
      - CONFIG_PATH=/config/config.json
      - NODE_ENV=production
    networks:
      - mcp-network

EOF
    fi
    
    # Add network configuration
    ssh "$HOST" "cat >> /tmp/docker-compose.yml" << 'EOF'
networks:
  mcp-network:
    driver: bridge
EOF
    
    # Move Docker Compose file to final location
    ssh "$HOST" "sudo mv /tmp/docker-compose.yml /opt/mcp-servers/docker-compose.yml"
    
    echo -e "${GREEN}✓ Docker Compose configuration created${NC}"
}

# Function to deploy services
deploy_services() {
    echo -e "${YELLOW}Deploying MCP services...${NC}"
    
    if [[ "$DRY_RUN" == true ]]; then
        echo -e "${YELLOW}[DRY RUN] Would deploy services${NC}"
        return
    fi
    
    ssh "$HOST" "cd /opt/mcp-servers && sudo docker compose up -d"
    
    echo -e "${GREEN}✓ Services deployed successfully${NC}"
}

# Function to check service status
check_status() {
    echo -e "${YELLOW}Checking service status...${NC}"
    
    ssh "$HOST" "cd /opt/mcp-servers && sudo docker compose ps"
}

# Main execution
main() {
    echo -e "${GREEN}=== WRLD MCP Server Deployment ===${NC}"
    echo -e "Host: $HOST"
    echo -e "Environment: $ENVIRONMENT"
    echo -e "Service: $SERVICE"
    echo -e "Action: $ACTION"
    
    if [[ "$DRY_RUN" == true ]]; then
        echo -e "${YELLOW}DRY RUN MODE - No changes will be made${NC}"
    fi
    
    echo ""
    
    # Check host connectivity
    check_host
    
    # Detect OS version
    detect_os
    
    # Perform action
    case $ACTION in
        deploy)
            install_docker
            install_op_cli
            copy_configs
            create_docker_compose
            deploy_services
            check_status
            ;;
        update)
            copy_configs
            ssh "$HOST" "cd /opt/mcp-servers && sudo docker compose pull && sudo docker compose up -d"
            check_status
            ;;
        restart)
            ssh "$HOST" "cd /opt/mcp-servers && sudo docker compose restart"
            check_status
            ;;
        stop)
            ssh "$HOST" "cd /opt/mcp-servers && sudo docker compose down"
            ;;
        status)
            check_status
            ;;
        *)
            echo -e "${RED}Unknown action: $ACTION${NC}"
            exit 1
            ;;
    esac
    
    echo ""
    echo -e "${GREEN}=== Deployment Complete ===${NC}"
}

# Run main function
main
