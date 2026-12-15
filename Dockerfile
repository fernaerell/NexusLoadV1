FROM node:24-bookworm-slim AS node-base

FROM python:3.9-slim-bookworm

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

# System depedencies for Node.js and HTTPS
RUN apt-get update \
    && apt-get install -y --no-install-recommends libstdc++6 ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Copy Node.js and npm from the official Node image
COPY --from=node-base /usr/local/bin/node /usr/local/bin/node
COPY --from=node-base /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -sf ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -sf ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

WORKDIR /app

# Install dependencies
COPY ai-engine/requirements.txt ./ai-engine/requirements.txt
RUN pip install -r ai-engine/requirements.txt

COPY backend/package.json backend/package-lock.json ./backend/
RUN cd backend && npm install

COPY frontend/package.json frontend/package-lock.json ./frontend/
RUN cd frontend && npm install

# Copy project source code
COPY ai-engine ./ai-engine
COPY backend ./backend
COPY frontend ./frontend
COPY docker-entrypoint.sh ./docker-entrypoint.sh

# Make sure the script is in LF format and executable
RUN sed -i 's/\r$//' /app/docker-entrypoint.sh \
    && chmod +x /app/docker-entrypoint.sh

# Build setup
ARG NEXT_PUBLIC_BACKEND_URL=
ARG BACKEND_PROXY_URL=http://127.0.0.1:5000
ENV NEXT_PUBLIC_BACKEND_URL=${NEXT_PUBLIC_BACKEND_URL} \
    BACKEND_PROXY_URL=${BACKEND_PROXY_URL}

RUN cp backend/.env.example backend/.env \
    && cd frontend && npm run build

EXPOSE 3000 5000 8000

# Start the application using the entrypoint script
CMD ["/app/docker-entrypoint.sh"]