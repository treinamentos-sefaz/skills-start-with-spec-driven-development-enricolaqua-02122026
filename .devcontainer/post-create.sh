#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if ! command -v pnpm >/dev/null 2>&1; then
  echo "[post-create] pnpm not found. Enabling corepack..."
  if ! corepack enable 2>/tmp/corepack-enable.log; then
    echo "[post-create] corepack enable failed (likely a permissions issue). Retrying with sudo..."
    sudo corepack enable
  fi
fi

echo "[post-create] Installing project dependencies..."
pnpm install --frozen-lockfile

echo "[post-create] Installing Playwright browser (Chromium)..."
if ! pnpm exec playwright install --with-deps chromium; then
  echo "[post-create] Error: Chromium browser or system dependency installation failed." >&2
  echo "[post-create] Fix the installation error above, then retry: pnpm exec playwright install --with-deps chromium" >&2
  exit 1
fi

echo "[post-create] Setup complete."
