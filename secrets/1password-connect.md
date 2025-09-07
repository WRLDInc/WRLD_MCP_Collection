# 1Password Connect Setup for MCP Servers

## Overview

This guide helps you set up 1Password Connect for secure secrets management across all MCP servers.

## Setup Instructions

### 1. Install 1Password CLI

```bash
# macOS
brew install 1password-cli

# Linux (Ubuntu/Debian)
curl -sS https://downloads.1password.com/linux/keys/1password.asc | \
  sudo gpg --dearmor --output /usr/share/keyrings/1password-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/$(dpkg --print-architecture) stable main" | \
  sudo tee /etc/apt/sources.list.d/1password.list
sudo apt update && sudo apt install 1password-cli
```

### 2. Sign in to 1Password

```bash
op signin
```

### 3. Create WRLD MCP Vault

Create a dedicated vault for MCP secrets:

```bash
op vault create "WRLD MCP"
```

### 4. Add Required Secrets

Use the following commands to add secrets to 1Password:

#### GitHub Secrets
```bash
op item create --category=login --title="GitHub MCP" --vault="WRLD MCP" \
  token[password]="YOUR_GITHUB_TOKEN" \
  organization[text]="WRLDInc"
```

#### Figma Secrets
```bash
op item create --category=login --title="Figma MCP" --vault="WRLD MCP" \
  access_token[password]="YOUR_FIGMA_ACCESS_TOKEN" \
  team_id[text]="YOUR_FIGMA_TEAM_ID"
```

#### Context7 Secrets
```bash
op item create --category=login --title="Context7 MCP" --vault="WRLD MCP" \
  api_key[password]="YOUR_CONTEXT7_API_KEY"
```

#### Atlassian Secrets
```bash
op item create --category=login --title="Atlassian MCP" --vault="WRLD MCP" \
  api_token[password]="YOUR_ATLASSIAN_API_TOKEN" \
  email[text]="YOUR_ATLASSIAN_EMAIL" \
  domain[text]="YOUR_ATLASSIAN_DOMAIN"
```

#### Grafana Secrets
```bash
op item create --category=login --title="Grafana MCP" --vault="WRLD MCP" \
  api_key[password]="YOUR_GRAFANA_API_KEY" \
  url[text]="YOUR_GRAFANA_URL"
```

#### Puppeteer Secrets (if using remote browser)
```bash
op item create --category=login --title="Puppeteer MCP" --vault="WRLD MCP" \
  browser_url[text]="YOUR_PUPPETEER_BROWSER_URL"
```

### 5. 1Password Connect Server (For Production)

For production deployments, set up 1Password Connect Server:

#### Install Connect Server
```bash
# Download the latest version
curl -sSfo op-connect.zip https://cache.agilebits.com/dist/1P/op-connect/latest/op-connect-linux-amd64.zip
unzip op-connect.zip
```

#### Configure Connect Server
Create `1password-credentials.json` with your credentials:
```json
{
  "verifier": "YOUR_VERIFIER",
  "encCredentials": "YOUR_ENCRYPTED_CREDENTIALS"
}
```

#### Docker Compose Configuration
```yaml
version: '3.8'
services:
  op-connect-api:
    image: 1password/connect-api:latest
    ports:
      - "8080:8080"
    volumes:
      - ./1password-credentials.json:/home/opuser/.op/1password-credentials.json
      - data:/home/opuser/.op/data
    environment:
      OP_SESSION: /home/opuser/.op/1password-credentials.json
      OP_LOG_LEVEL: info

  op-connect-sync:
    image: 1password/connect-sync:latest
    ports:
      - "8081:8080"
    volumes:
      - ./1password-credentials.json:/home/opuser/.op/1password-credentials.json
      - data:/home/opuser/.op/data
    environment:
      OP_SESSION: /home/opuser/.op/1password-credentials.json
      OP_LOG_LEVEL: info

volumes:
  data:
```

## Environment Variables

Set these environment variables for local development:

```bash
# Add to ~/.bashrc or ~/.zshrc
export OP_VAULT="WRLD MCP"
export OP_CONNECT_HOST="http://localhost:8080"  # For production
export OP_CONNECT_TOKEN="YOUR_CONNECT_TOKEN"     # For production
```

## Testing Connection

Test your 1Password setup:

```bash
# List vaults
op vault list

# Get a specific secret
op item get "GitHub MCP" --vault="WRLD MCP"

# Test with environment variable
export GITHUB_TOKEN=$(op item get "GitHub MCP" --vault="WRLD MCP" --fields token)
echo $GITHUB_TOKEN
```

## Security Best Practices

1. **Never commit credentials** - All credential files should be in .gitignore
2. **Use service tokens** for automated systems
3. **Rotate secrets regularly** - Set up rotation reminders in 1Password
4. **Audit access logs** - Regular review of 1Password access logs
5. **Use unique secrets** per environment (dev, staging, production)

## Warp Integration

To use 1Password secrets in Warp, add to your Warp configuration:

```json
{
  "mcp": {
    "secretsProvider": "1password",
    "secretsConfig": {
      "vault": "WRLD MCP",
      "connectHost": "http://localhost:8080"
    }
  }
}
```

## Troubleshooting

### Common Issues

1. **"op: command not found"**
   - Ensure 1Password CLI is installed and in PATH

2. **"Authentication required"**
   - Run `op signin` again

3. **"Vault not found"**
   - Ensure you've created the "WRLD MCP" vault

4. **Connection refused to Connect Server**
   - Check if Docker containers are running
   - Verify port 8080 is not in use

### Debug Mode

Enable debug logging:
```bash
export OP_LOG_LEVEL=debug
op item get "GitHub MCP" --vault="WRLD MCP"
```

## Next Steps

After setting up 1Password:
1. Configure each MCP server with the appropriate secrets
2. Test secret retrieval in your development environment
3. Set up Connect Server for production deployments
4. Configure CI/CD pipelines to use service tokens
