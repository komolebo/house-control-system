#!/usr/bin/env bash
# Run this in the WSL (Ubuntu) console, not in PowerShell or Git Bash: Docker is installed there.
# Builds and starts all parts in containers. To do that for one part only: ./start.sh tablet-back
set -e
cd "$(dirname "$0")"
[ -f .env ] || cp .env.example .env
docker compose up -d --build "$@"
docker compose ps
