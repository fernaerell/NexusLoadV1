#!/usr/bin/env bash
set -euo pipefail

pids=()

cleanup() {
  echo ""
  echo "Stopping all services..."
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
  wait 2>/dev/null || true
}

trap cleanup INT TERM EXIT

# AI Engine
(
  cd /app/ai-engine
  uvicorn app.main:app --host 0.0.0.0 --port 8000 2>&1 | sed "s/^/[ai-engine] /"
) &
pids+=($!)

# Backend
(
  cd /app/backend
  PORT=5000 AI_ENGINE_MODEL_VERSION="${AI_ENGINE_MODEL_VERSION:-v3b}" npm start 2>&1 | sed "s/^/[backend] /"
) &
pids+=($!)

# Frontend
(
  cd /app/frontend
  PORT="${PORT:-3000}" npm run start -- -H 0.0.0.0 -p "${PORT:-3000}" 2>&1 | sed "s/^/[frontend] /"
) &
pids+=($!)

wait -n "${pids[@]}"