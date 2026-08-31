#!/usr/bin/env bash
# Idempotent, forward-compatible bootstrap for the claude-code Cloud Agent
# environment. The repository currently has no application code, so this script
# is a clean no-op today. As project files are added, it auto-detects common
# ecosystems and installs their dependencies. It must stay idempotent and must
# terminate: no dev servers, migrations, or interactive prompts belong here.
set -euo pipefail

cd "$(dirname "$0")/.."

log() { printf '[install] %s\n' "$*"; }

did_work=0

if [ -f package.json ]; then
  did_work=1
  if [ -f package-lock.json ]; then
    log "Node project detected (package-lock.json) -> npm ci"
    npm ci
  elif [ -f pnpm-lock.yaml ]; then
    log "Node project detected (pnpm-lock.yaml) -> corepack pnpm install --frozen-lockfile"
    corepack enable >/dev/null 2>&1 || true
    corepack pnpm install --frozen-lockfile
  elif [ -f yarn.lock ]; then
    log "Node project detected (yarn.lock) -> corepack yarn install --frozen-lockfile"
    corepack enable >/dev/null 2>&1 || true
    corepack yarn install --frozen-lockfile
  else
    log "Node project detected (no lockfile) -> npm install"
    npm install
  fi
fi

if [ -f requirements.txt ]; then
  did_work=1
  log "Python requirements.txt detected -> pip3 install -r requirements.txt"
  pip3 install --user -r requirements.txt
fi

if [ -f pyproject.toml ]; then
  did_work=1
  log "Python pyproject.toml detected -> pip3 install ."
  pip3 install --user .
fi

if [ -f go.mod ]; then
  did_work=1
  log "Go module detected -> go mod download"
  go mod download
fi

if [ -f Cargo.toml ]; then
  did_work=1
  log "Rust crate detected -> cargo fetch"
  cargo fetch
fi

if [ "$did_work" -eq 0 ]; then
  log "No dependency manifests found; nothing to install. Toolchains available:"
  log "  node $(node --version 2>/dev/null || echo 'n/a'), python $(python3 --version 2>/dev/null | awk '{print $2}' || echo 'n/a'), go $(go version 2>/dev/null | awk '{print $3}' || echo 'n/a'), rust $(rustc --version 2>/dev/null | awk '{print $2}' || echo 'n/a')"
fi

log "install complete"
