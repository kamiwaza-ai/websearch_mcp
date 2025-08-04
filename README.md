# WebSearch MCP Server

A Model Context Protocol (MCP) server that provides web search capabilities to AI assistants using the Tavily API. This server is compatible with the Kamiwaza Tool Shed for easy MCP deployments.

## Overview

This MCP server exposes a `web_search` tool that enables AI models to search the internet and retrieve relevant information through the Tavily search API.

## Features

- 🔍 Web search functionality via Tavily API
- 🐳 Docker support with multi-architecture builds (amd64/arm64)
- 🚀 Compatible with Kamiwaza Tool Shed deployments
- 🔄 Auto-versioning support
- 📦 FastMCP framework for reliable MCP implementation
- 🏥 Built-in health checks

## Prerequisites

- Docker with buildx support
- Python 3.11+ (for local development)
- Tavily API key ([Get one here](https://tavily.com))
- Docker Hub account (for building and publishing)

## Quick Start

### Running Locally

1. Clone the repository:
```bash
git clone https://github.com/yourusername/websearch_mcp.git
cd websearch_mcp
```

2. Create a `.env` file:
```bash
TAVILY_API_KEY=your_tavily_api_key_here
```

3. Run with Docker Compose:
```bash
docker-compose up
```

The server will be available at `http://localhost:8000/mcp`

### Running with Python

1. Create and activate a virtual environment:
```bash
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

2. Install dependencies:
```bash
pip install -r requirements.txt
```

3. Run the server:
```bash
python server.py
```

## Building for Kamiwaza Tool Shed

The included build script (`scripts/build-mcp.sh`) automates the process of building and preparing your MCP server for deployment to the Kamiwaza Tool Shed.

### Build Script Usage

```bash
./scripts/build-mcp.sh [version] [docker-org]
```

**Parameters:**
- `version` (optional): Version tag (e.g., `v1.0.5`). If omitted, auto-increments from the latest version
- `docker-org` (optional): Your Docker Hub organization/username. Defaults to `kamiwazaai` (change this!)

### Building Your Own Version

1. **Set up your Docker Hub account** and create a repository for your MCP server

2. **Run the build script with your Docker organization:**
```bash
# Auto-increment version
./scripts/build-mcp.sh "" your-docker-org

# Or specify a version
./scripts/build-mcp.sh v1.0.0 your-docker-org
```

3. **The script will:**
   - Build multi-architecture Docker images (amd64/arm64)
   - Push to your Docker Hub repository
   - Generate a JSON configuration file in `mcp_garden_config/`

### What the Build Script Does

1. **Version Management**: 
   - Automatically increments patch version if no version specified
   - Reads latest version from `mcp_garden_config/` directory

2. **Docker Build**:
   - Uses Docker buildx for multi-architecture support
   - Creates images for both amd64 and arm64 platforms
   - Tags with both version and `latest`

3. **MCP Garden Configuration**:
   - Generates JSON configuration files compatible with Kamiwaza Tool Shed
   - Includes all necessary metadata and Docker Compose configuration
   - Outputs to `mcp_garden_config/websearch-mcp-mcp-{version}.json`

### Example Build

```bash
# First build
./scripts/build-mcp.sh v1.0.0 mycompany
# Output: mycompany/websearch-mcp:v1.0.0

# Auto-increment build
./scripts/build-mcp.sh "" mycompany
# Output: mycompany/websearch-mcp:v1.0.1 (auto-incremented)
```

## Configuration

### Environment Variables

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `TAVILY_API_KEY` | Yes | - | Your Tavily API key |
| `PORT` | No | 8000 | Server port |
| `MCP_PORT` | No | 8000 | MCP server port (alias for PORT) |
| `MCP_PATH` | No | /mcp | MCP endpoint path |

### Resource Limits

The Docker deployment includes these resource limits:
- CPU: 0.5 cores
- Memory: 512MB

## MCP Tool

The server exposes a single tool:

### `web_search`

Searches the web for information using Tavily API.

**Parameters:**
- `query` (string, required): The search query

**Returns:**
- List of search results with titles, URLs, and content snippets

## Deployment to Kamiwaza Tool Shed

After building your Docker image:

1. The build script generates a JSON config in `mcp_garden_config/`
2. Submit this configuration to the Kamiwaza Tool Shed administrators
3. Your MCP server will be available for deployment through the Tool Shed

### How Environment Variables Work in Kamiwaza Tool Shed

The Kamiwaza Tool Shed handles environment variable injection automatically. When users deploy your MCP server:

1. **Required Variables**: Users must provide values for required environment variables (like `TAVILY_API_KEY`)
2. **Default Values**: The Tool Shed uses the defaults specified in your JSON config
3. **Variable Mapping**: The generated `compose_yml` in your JSON config defines how variables are passed:

```yaml
environment:
  - TAVILY_API_KEY=${TAVILY_API_KEY}      # User must provide
  - MCP_PORT=${MCP_PORT:-8000}           # Defaults to 8000 
  - MCP_PATH=${MCP_PATH:-/mcp}           # Defaults to /mcp
  - PORT=${PORT:-8000}                   # Defaults to 8000
```

The JSON configuration generated by the build script includes:
- `required_env_vars`: Variables users must provide (e.g., API keys)
- `env_defaults`: Default values for optional variables

Example from generated JSON:
```json
{
  "required_env_vars": ["TAVILY_API_KEY"],
  "env_defaults": {
    "MCP_PORT": "8000",
    "MCP_PATH": "/mcp",
    "PORT": "8000"
  }
}
```

When deployed through the Tool Shed, users will be prompted to enter their `TAVILY_API_KEY`, while other variables use the defaults unless overridden.

## Development

### Project Structure

```
websearch_mcp/
├── server.py              # Main MCP server implementation
├── requirements.txt       # Python dependencies
├── Dockerfile            # Docker image definition
├── docker-compose.yml    # Local development compose file
├── scripts/
│   └── build-mcp.sh     # Build and deployment script
└── mcp_garden_config/   # Generated MCP Garden configurations
```

### Testing

Run the server locally and test the web search endpoint:
```bash
# Using the MCP client of your choice, connect to http://localhost:8000/mcp
# Call the web_search tool with a query
```

## License

MIT

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Support

For issues and questions:
- Open an issue on GitHub
- Check the [Tavily API documentation](https://docs.tavily.com)
- Review the [MCP specification](https://modelcontextprotocol.io)