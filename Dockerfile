# Railway-optimized Dockerfile for Claude Code UI
# Enables running Claude Code from your phone without a desktop

FROM node:20-bookworm-slim

# Install system dependencies
# - git: for git operations
# - python3, make, g++: for native module compilation (better-sqlite3, node-pty)
# - procps: for process management
RUN apt-get update && apt-get install -y \
    git \
    python3 \
    make \
    g++ \
    procps \
    && rm -rf /var/lib/apt/lists/*

# Create app directory
WORKDIR /app

# Create persistent data directory structure
# This will be mounted as a Railway volume
RUN mkdir -p /data/.claude/projects \
    /data/.claude/commands \
    /data/.cursor \
    /data/.codex \
    /data/database

# Set HOME to our persistent data directory
# This ensures ~/.claude points to persistent storage
ENV HOME=/data

# Copy package files first for better caching
COPY package*.json ./

# Install all dependencies (including devDependencies for build)
RUN npm ci

# Copy source code
COPY . .

# Build the frontend
RUN npm run build

# Remove devDependencies to slim down the image
RUN npm prune --production

# Environment variables for Railway
ENV PORT=3001
ENV NODE_ENV=production
ENV DATABASE_PATH=/data/database/auth.db
ENV VITE_IS_PLATFORM=true

# Expose the port
EXPOSE 3001

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD node -e "fetch('http://localhost:3001/api/health').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

# Start the server
CMD ["npm", "run", "server"]
