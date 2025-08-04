#!/bin/bash

# Build script for WebSearch MCP Server with auto-increment versioning
# Usage: ./build-mcp.sh [version] [docker-org]

set -e  # Exit on error

# Function to increment version
increment_version() {
    local version=$1
    # Remove 'v' prefix if present
    version=${version#v}
    
    # Split into major.minor.patch
    IFS='.' read -r major minor patch <<< "$version"
    
    # Increment patch version
    patch=$((patch + 1))
    
    echo "v${major}.${minor}.${patch}"
}

# Function to get latest version from mcp_garden_config directory
get_latest_version() {
    local config_dir="mcp_garden_config"
    local latest_version="v1.0.0"
    
    if [ -d "$config_dir" ]; then
        # Find all json files and extract versions
        for file in "$config_dir"/${MCP_NAME}-mcp-v*.json; do
            if [ -f "$file" ]; then
                # Extract version from filename
                local filename=$(basename "$file")
                local version=$(echo "$filename" | sed -n 's/.*-mcp-\(v[0-9.]*\)\.json/\1/p')
                if [ ! -z "$version" ]; then
                    latest_version=$version
                fi
            fi
        done
    fi
    
    echo "$latest_version"
}

# Configuration
MCP_NAME="websearch-mcp"
DOCKER_ORG=${2:-"kamiwazaai"}
BUILDER_NAME="mcp-builder"

# If no version provided, auto-increment from latest
if [ -z "$1" ]; then
    LATEST_VERSION=$(get_latest_version)
    VERSION=$(increment_version "$LATEST_VERSION")
    echo "Auto-incrementing from $LATEST_VERSION to $VERSION"
else
    VERSION=$1
fi

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 Building WebSearch MCP Server ${VERSION}${NC}"
echo -e "${YELLOW}Docker Organization: ${DOCKER_ORG}${NC}"

# Ensure docker buildx is available
if ! docker buildx version &> /dev/null; then
    echo -e "${RED}Docker buildx is not available. Please install Docker Desktop or enable buildx.${NC}"
    exit 1
fi

# Create and use a new builder instance if it doesn't exist
if ! docker buildx ls | grep -q $BUILDER_NAME; then
    echo -e "${YELLOW}Creating new buildx builder: ${BUILDER_NAME}${NC}"
    docker buildx create --name $BUILDER_NAME --use
else
    echo -e "${YELLOW}Using existing buildx builder: ${BUILDER_NAME}${NC}"
    docker buildx use $BUILDER_NAME
fi

# Bootstrap the builder
docker buildx inspect --bootstrap

# Build and push multi-architecture image
echo -e "${GREEN}Building and pushing Docker image...${NC}"
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t $DOCKER_ORG/$MCP_NAME:$VERSION \
  -t $DOCKER_ORG/$MCP_NAME:latest \
  -f Dockerfile \
  --push \
  .

if [ $? -ne 0 ]; then
    echo -e "${RED}Failed to build and push Docker image${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Docker image built and pushed successfully${NC}"

# Ensure mcp_garden_config directory exists
mkdir -p mcp_garden_config

# Generate the docker-compose content for MCP Garden
# First, create a temporary file with the processed docker-compose
TEMP_COMPOSE=$(mktemp)
cat > "$TEMP_COMPOSE" << EOF
version: "3.8"

services:
  mcp-server:
    image: $DOCKER_ORG/$MCP_NAME:$VERSION
    ports:
      - "8000"  # Let App Garden allocate the host port
    environment:
      - TAVILY_API_KEY=\${TAVILY_API_KEY}
      - MCP_PORT=\${MCP_PORT:-8000}
      - MCP_PATH=\${MCP_PATH:-/mcp}
      - PORT=\${PORT:-8000}
    extra_hosts:
      - "host.docker.internal:host-gateway"
    healthcheck:
      test: ["CMD", "python", "-c", "import socket; s = socket.socket(); s.settimeout(2); s.connect(('localhost', 8000)); s.close()"]
      interval: 30s
      timeout: 3s
      retries: 3
      start_period: 5s
    deploy:
      resources:
        limits:
          cpus: "0.5"
          memory: "512M"
EOF

# Convert the compose content to a JSON-escaped string
COMPOSE_CONTENT=$(python3 -c "
import json
with open('$TEMP_COMPOSE', 'r') as f:
    content = f.read()
print(json.dumps(content))
" | sed 's/^"//;s/"$//')

# Clean up temp file
rm "$TEMP_COMPOSE"

# Generate the MCP Garden JSON file
JSON_FILE="mcp_garden_config/${MCP_NAME}-mcp-${VERSION}.json"

echo -e "${GREEN}Generating MCP Garden JSON file: ${JSON_FILE}${NC}"

cat > "$JSON_FILE" << EOF
{
  "name": "mcp-websearch",
  "version": "${VERSION#v}",
  "source_type": "kamiwaza",
  "visibility": "public",
  "description": "Web search capabilities for AI assistants using Tavily API. This MCP server provides a web_search tool that enables AI models to search the internet and retrieve relevant information.",
  "category": "tools",
  "tags": ["mcp", "search", "web", "tavily", "internet", "ai-tools"],
  "author": "${DOCKER_ORG}",
  "license": "MIT",
  "homepage": "https://github.com/${DOCKER_ORG}/${MCP_NAME}",
  "image": "$DOCKER_ORG/$MCP_NAME:$VERSION",
  "compose_yml": "$COMPOSE_CONTENT",
  "risk_tier": 1,
  "verified": false,
  "capabilities": ["web_search", "internet_access"],
  "required_env_vars": ["TAVILY_API_KEY"],
  "env_defaults": {
    "MCP_PORT": "8000",
    "MCP_PATH": "/mcp",
    "PORT": "8000"
  }
}
EOF

echo -e "${GREEN}✅ MCP Garden JSON file generated: ${JSON_FILE}${NC}"
echo ""
echo -e "${YELLOW}Summary:${NC}"
echo -e "  Version: ${VERSION}"
echo -e "  Docker image: $DOCKER_ORG/$MCP_NAME:$VERSION"
echo -e "  JSON config: ${JSON_FILE}"
echo ""
echo -e "${YELLOW}To add this MCP to the garden:${NC}"
echo -e "1. Copy the contents of ${JSON_FILE}"
echo -e "2. Add it to the mcps.json file in the Kamiwaza garden"
echo -e "3. Run the import_mcp_servers.py script"
echo ""
echo -e "${GREEN}Build complete! 🎉${NC}"
echo ""
echo -e "${YELLOW}To test locally:${NC}"
echo -e "  docker-compose up"