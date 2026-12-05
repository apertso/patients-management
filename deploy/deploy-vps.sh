#!/usr/bin/env bash
set -euo pipefail

deploy() {
  local revision=${SSH_ORIGINAL_COMMAND:-${1:-}}
  if [[ ! $revision =~ ^[0-9a-f]{40}$ ]]; then
    echo 'Expected a main-branch commit SHA' >&2
    return 1
  fi

  cd /root/projects/patients-management
  exec 9>.git/deploy.lock
  flock 9

  git fetch --no-tags origin main
  if [[ $revision != "$(git rev-parse FETCH_HEAD)" ]]; then
    echo "Skipping $revision because main has advanced"
    return
  fi
  git merge --ff-only "$revision"
  test "$(git rev-parse HEAD)" = "$revision"

  local -a compose=(docker compose --env-file .env.production -f docker-compose.prod.yml -f docker-compose.vps.yml)
  "${compose[@]}" --parallel 1 build
  # One-time cleanup of the previous project, which ran Caddy and auto-named containers.
  docker compose -p patients-management-vps down --remove-orphans 2>/dev/null || true
  "${compose[@]}" up -d --no-build --remove-orphans

  for attempt in {1..30}; do
    if "${compose[@]}" exec -T api wget -q -O /dev/null http://127.0.0.1:4000/api/health &&
      "${compose[@]}" exec -T web wget -q -O /dev/null http://127.0.0.1:3000/login; then
      echo "Deployed $revision"
      return
    fi
    sleep 2
  done
  "${compose[@]}" ps
  echo 'The web or API health check failed' >&2
  return 1
}

deploy "$@"
