# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Model Context Protocol (MCP) server that provides web search functionality using the Tavily API. The server exposes a `web_search` tool that can be used by MCP clients to search the web.

## Key Components

- **server.py**: Main MCP server implementation using FastMCP framework
  - Runs on configurable port (default: 10000)
  - Exposes `web_search` tool that interfaces with Tavily API
  - Uses streamable-http transport

## Environment Setup

Required environment variables:
- `TAVILY_API_KEY`: API key for Tavily search service (required)
- `PORT`: Server port (optional, defaults to 10000)

## Development Commands

### Running the Server
```bash
python server.py
```

### Managing Dependencies
The project uses a virtual environment (`venv/`). Key dependencies:
- `fastmcp`: MCP server framework
- `tavily-python`: Tavily API client
- `python-dotenv`: Environment variable management

### Installing Dependencies
```bash
./venv/bin/pip install -r requirements.txt  # if requirements.txt exists
# or
./venv/bin/pip install fastmcp tavily-python python-dotenv
```

## Architecture Notes

The server follows a simple architecture:
1. FastMCP server initialization with host "0.0.0.0" and configurable port
2. Single tool endpoint (`web_search`) that accepts a query string
3. Tavily client handles the actual web search API calls
4. Results are returned as a list of dictionaries containing search results

## MCP Integration

This server is designed to be used as an MCP tool provider. Clients can connect to it via the streamable-http transport and use the `web_search` tool to perform web searches.