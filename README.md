# Pleroma Docker

This repository is a Docker-first route for a from-source Pleroma install based on the Debian instructions.

It builds a container from the Pleroma source repository, runs PostgreSQL in a second container, and keeps the generated config and data in Docker volumes.

## First Run

1. Copy [.env.example](.env.example) to `.env` and set your domain plus database password.
2. Build the image with `docker compose build`.
3. Start PostgreSQL with `docker compose up -d db`.
4. Run `docker compose --profile setup run --rm setup` to generate the config, create the database, run migrations, seed in-database configuration when `PLEROMA_DB_CONFIGURABLE=Y`, and optionally create the first admin user.
5. Start the full stack with `docker compose up -d`.

If you run `docker compose up` before step 4, the Pleroma container will stop with a setup reminder instead of crash-looping.

The one-shot `setup` service is only enabled through the `setup` profile so it does not start during the normal app launch.

## Optional Frontend

If you want a custom Pleroma-FE build, set `PLEROMA_FE_REPO` and `PLEROMA_FE_REF`, then start the optional frontend profile with:

```sh
docker compose --profile frontend up -d frontend
```

The frontend container builds the selected Pleroma-FE repo/ref and serves the static output on port `8080`.

## Custom Modules

Custom Elixir modules, including MRF policies, are loaded from `PLEROMA_MODULES_DIR`. By default, the stack mounts `./pleroma_modules` into `/opt/pleroma/instance/modules` inside the container.

That directory is compiled at startup, so keep only `.ex` source files there. Do not place Markdown or other non-Elixir files in it, or the app will fail to boot.

If your custom module is source-only, put it under that directory and make sure it is compiled into the runtime module path you deploy. If you package modules into the image instead, rebuild the backend image after each change.

There is a minimal example policy in [pleroma_modules/noop_policy.ex](pleroma_modules/noop_policy.ex).

## Storage Layout

- `./pleroma_uploads` stores uploaded media and maps to `PLEROMA_UPLOADS_DIR`.
- `./pleroma_static` stores the instance static directory and maps to `PLEROMA_STATIC_DIR`.
- Put custom HTML files, logo assets, and other directly served files in `./pleroma_static`.

## Setup Variables

The setup command reads its values from environment variables. At minimum, set `PLEROMA_HOSTNAME`, `PLEROMA_DEFAULT_LOCALE`, and `POSTGRES_PASSWORD`. If you want the setup command to create the first admin user automatically, set `PLEROMA_BOOTSTRAP_ADMIN=Y` together with `PLEROMA_ADMIN_USERNAME` and `PLEROMA_ADMIN_USER_EMAIL`.

If `PLEROMA_DB_CONFIGURABLE=Y`, the first-run setup also imports the generated config into Pleroma's ConfigDB so the AdminFE can manage it immediately after startup.

## What The Stack Does

- `db` provides PostgreSQL.
- `pleroma` clones the source tree, installs dependencies, compiles the app, and runs migrations before starting Phoenix.
- `frontend` optionally builds and serves a custom Pleroma-FE instance.
- `setup` is handled by the same container image and can generate the initial config non-interactively.
- `pleroma_config` stores the generated configuration.
- `pleroma_uploads` stores uploaded media.
- `pleroma_static` stores custom HTML and other static files.

## After Startup

Create your first admin user with:

```sh
docker compose exec pleroma mix pleroma.user new <username> <email> --admin
```

