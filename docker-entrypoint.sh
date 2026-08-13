#!/bin/sh
set -eu

cd /opt/pleroma

if [ "${1:-}" = "setup" ]; then
  shift
  exec /usr/local/bin/docker-setup.sh "$@"
fi

if [ ! -f config/prod.secret.exs ]; then
  cat <<'EOF'
Missing /opt/pleroma/config/prod.secret.exs.
Run the setup command first:
  docker compose run --rm pleroma setup
EOF
  exit 1
fi

mix ecto.create || true
mix ecto.migrate

exec "$@"