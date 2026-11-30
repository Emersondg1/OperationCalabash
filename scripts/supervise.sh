#!/usr/bin/env bash
set -u

cd "$(dirname "$0")/.."
[[ -f .env ]] && { set -a; source .env; set +a; }

COMPOSE="docker compose -f platform/docker-compose.yml --env-file .env"
INTERVAL="${1:-15}"

while true; do
  $COMPOSE up -d --scale app=3 >/dev/null 2>&1 || true

  for cid in $(docker ps -aq -f "status=paused"); do
    docker unpause "$cid" >/dev/null 2>&1 || true
  done

  sleep "$INTERVAL"
done
