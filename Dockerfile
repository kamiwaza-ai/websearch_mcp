FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Copy requirements first for better caching
COPY requirements.txt .

# Install dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY server.py .

# Set environment variables with defaults
ENV MCP_PORT=8000
ENV MCP_PATH=/mcp
ENV PORT=8000

# Health check - check if the port is listening
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD python -c "import socket; s = socket.socket(); s.settimeout(2); s.connect(('localhost', ${MCP_PORT:-8000})); s.close()" || exit 1

# Run the server
CMD ["python", "-u", "server.py"]