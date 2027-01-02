#!/usr/bin/env bash
# Run this in the WSL (Ubuntu) console, not in PowerShell or Git Bash: Docker is installed there.
# Stops all parts and keeps the test data. To delete the test data as well: ./stop.sh -v
set -e
cd "$(dirname "$0")"
docker compose down "$@"
