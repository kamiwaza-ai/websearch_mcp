
from mcp.server.fastmcp import FastMCP
from tavily import TavilyClient
from dotenv import load_dotenv
from typing import Dict, List
import os
import logging
import json

# Configure logging with force=True to override any existing configuration
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    force=True,
    handlers=[logging.StreamHandler()]
)
logger = logging.getLogger("websearch_mcp")

# Also print to ensure we see output
print("=== WebSearch MCP Server Starting ===", flush=True)
logger.info("=== WebSearch MCP Server Starting ===")
logger.info("Loading environment variables...")
load_dotenv()

# Log environment status
logger.info(f"Environment variables loaded: {list(os.environ.keys())[:5]}...")  # Show first 5 env vars

if "TAVILY_API_KEY" not in os.environ:
    logger.error("TAVILY_API_KEY environment variable not set")
    raise Exception("TAVILY_API_KEY environment variable not set")
  
# Tavily API key
TAVILY_API_KEY = os.environ["TAVILY_API_KEY"]
logger.info(f"Tavily API key loaded (length: {len(TAVILY_API_KEY)})")

# Initialize Tavily client
tavily_client = TavilyClient(TAVILY_API_KEY)
logger.info("Tavily client initialized successfully")

PORT = int(os.environ.get("PORT", os.environ.get("MCP_PORT", 8000)))
MCP_PATH = os.environ.get("MCP_PATH", "/mcp")
logger.info(f"Server configuration: PORT={PORT}, MCP_PATH={MCP_PATH}")

# Create an MCP server
logger.info("Creating FastMCP server instance...")
mcp = FastMCP("web-search", host="0.0.0.0", port=PORT)
logger.info(f"MCP server created: web-search on 0.0.0.0:{PORT}")
logger.info(f"MCP server endpoints will be available at http://0.0.0.0:{PORT}{MCP_PATH}")

# Health check will be handled by FastMCP's built-in endpoints

# Add a tool that uses Tavily
logger.info("Registering web_search tool...")

@mcp.tool()
def web_search(query: str) -> List[Dict]:
    """
    Use this tool to search the web for information.

    Args:
        query: The search query.

    Returns:
        The search results.
    """
    print(f"[WEB_SEARCH] Request received: '{query}'", flush=True)
    logger.info(f"Web search request received: '{query}'")
    try:
        logger.debug(f"Sending query to Tavily API: '{query}'")
        response = tavily_client.search(query)
        
        # Log response details
        results = response.get("results", [])
        logger.info(f"Tavily API returned {len(results)} results for query: '{query}'")
        
        # Log first result for debugging (if any)
        if results:
            first_result = results[0]
            logger.debug(f"First result: title='{first_result.get('title', 'N/A')}', url='{first_result.get('url', 'N/A')}'")
        
        return results
    except Exception as e:
        logger.error(f"Error during Tavily search for query '{query}': {str(e)}", exc_info=True)
        return []  # Return empty list instead of string for consistent typing

# Log available tools
logger.info(f"Tool registration complete. Available tools: web_search")
print("[SERVER] Tool registration complete. Available tools: web_search", flush=True)

# Run the server
if __name__ == "__main__":
    print(f"[SERVER] Starting MCP server on port {PORT}...", flush=True)
    logger.info("Starting MCP server with streamable-http transport...")
    logger.info(f"Server will listen on http://0.0.0.0:{PORT}")
    logger.info(f"MCP endpoint: http://0.0.0.0:{PORT}{MCP_PATH}")
    try:
        mcp.run(transport="streamable-http")
    except Exception as e:
        print(f"[ERROR] Failed to start server: {str(e)}", flush=True)
        logger.error(f"Failed to start MCP server: {str(e)}", exc_info=True)
        raise