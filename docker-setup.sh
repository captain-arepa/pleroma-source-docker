#!/bin/sh
set -eu

cd /opt/pleroma

domain=${PLEROMA_HOSTNAME:-pleroma.example.com}
instance_name=${PLEROMA_INSTANCE_NAME:-Pleroma}
admin_email=${PLEROMA_ADMIN_EMAIL:-}
notify_email=${PLEROMA_NOTIFY_EMAIL:-}
db_host=${PLEROMA_DB_HOST:-db}
db_name=${POSTGRES_DB:-pleroma}
db_user=${POSTGRES_USER:-pleroma}
db_pass=${POSTGRES_PASSWORD:-pleroma}
listen_ip=${PLEROMA_LISTEN_IP:-0.0.0.0}
listen_port=${PLEROMA_LISTEN_PORT:-4000}
uploads_dir=${PLEROMA_UPLOADS_DIR:-/var/lib/pleroma/uploads}
static_dir=${PLEROMA_STATIC_DIR:-/var/lib/pleroma/static}
admin_user=${PLEROMA_ADMIN_USERNAME:-}
admin_user_email=${PLEROMA_ADMIN_USER_EMAIL:-}
bootstrap_admin=${PLEROMA_BOOTSTRAP_ADMIN:-N}
seed_config_db=N
indexable_flag=$(printf '%s' "${PLEROMA_INDEXABLE:-Y}" | tr '[:upper:]' '[:lower:]')
db_configurable_flag=$(printf '%s' "${PLEROMA_DB_CONFIGURABLE:-Y}" | tr '[:upper:]' '[:lower:]')
strip_uploads_location_flag=$(printf '%s' "${PLEROMA_STRIP_UPLOADS_LOCATION:-N}" | tr '[:upper:]' '[:lower:]')
read_uploads_description_flag=$(printf '%s' "${PLEROMA_READ_UPLOADS_DESCRIPTION:-Y}" | tr '[:upper:]' '[:lower:]')
anonymize_uploads_flag=$(printf '%s' "${PLEROMA_ANONYMIZE_UPLOADS:-N}" | tr '[:upper:]' '[:lower:]')
dedupe_uploads_flag=$(printf '%s' "${PLEROMA_DEDUPE_UPLOADS:-N}" | tr '[:upper:]' '[:lower:]')

mkdir -p config

if [ -d /tmp/pleroma-default-config ]; then
    cp -n /tmp/pleroma-default-config/*.exs config/
fi

if [ ! -f config/prod.secret.exs ]; then
    mix local.hex --force >/dev/null
    mix local.rebar --force >/dev/null
    set -- \
        --force \
        --output config/generated_config.exs \
        --output-psql config/setup_db.psql \
        --domain "$domain" \
        --instance-name "$instance_name" \
        --dbhost "$db_host" \
        --dbname "$db_name" \
        --dbuser "$db_user" \
        --dbpass "$db_pass" \
        --rum N \
        --indexable "$indexable_flag" \
        --db-configurable "$db_configurable_flag" \
        --uploads-dir "$uploads_dir" \
        --static-dir "$static_dir" \
        --listen-ip "$listen_ip" \
        --listen-port "$listen_port" \
        --strip-uploads-location "$strip_uploads_location_flag" \
        --read-uploads-description "$read_uploads_description_flag" \
        --anonymize-uploads "$anonymize_uploads_flag" \
        --dedupe-uploads "$dedupe_uploads_flag" \

    if [ -n "$admin_email" ]; then
    set -- "$@" --admin-email "$admin_email"
    fi

    if [ -n "$notify_email" ]; then
    set -- "$@" --notify-email "$notify_email"
    fi

    mix pleroma.instance gen \
    "$@"

    mv config/generated_config.exs config/prod.secret.exs

    if [ "$db_configurable_flag" = "y" ]; then
        seed_config_db=Y
    fi
fi

mix ecto.create || true
mix ecto.migrate

if [ "$seed_config_db" = "Y" ]; then
    mix pleroma.config migrate_to_db
fi

if [ "$bootstrap_admin" = "Y" ]; then
    if [ -z "$admin_user" ] || [ -z "$admin_user_email" ]; then
    echo "PLEROMA_BOOTSTRAP_ADMIN=Y requires PLEROMA_ADMIN_USERNAME and PLEROMA_ADMIN_USER_EMAIL" >&2
    exit 1
    fi

    mix pleroma.user new "$admin_user" "$admin_user_email" --admin || true
fi

echo "Setup complete. Start the app with: docker compose up -d"