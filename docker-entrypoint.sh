#!/bin/sh
set -eu

cd /opt/pleroma

chown -R pleroma:pleroma /opt/pleroma/config /opt/pleroma/instance /var/lib/pleroma /tmp/mix /tmp/hex /tmp/rebar3 2>/dev/null || true

export HOME=/var/lib/pleroma

if [ -d /tmp/pleroma-default-config ]; then
    cp -n /tmp/pleroma-default-config/*.exs config/
fi

mkdir -p /opt/pleroma/instance/modules

if [ "${1:-}" = "setup" ]; then
    shift
    exec gosu pleroma /usr/local/bin/docker-setup.sh "$@"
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

exec gosu pleroma "$@"