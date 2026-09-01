FROM hexpm/elixir:1.18.4-erlang-25.0.4-debian-bookworm-20260803-slim

ARG DEBIAN_FRONTEND=noninteractive
ARG PleromaRepo=https://git.pleroma.social/pleroma/pleroma.git
ARG PleromaRef=stable

ENV MIX_ENV=prod \
	ERL_AFLAGS="+A 4" \
	HOME=/var/lib/pleroma

RUN apt-get update && apt-get install -y --no-install-recommends \
	build-essential \
	ca-certificates \
	cmake \
	curl \
	git \
	libimage-exiftool-perl \
	libmagic-dev \
	libssl-dev \
	gosu \
	postgresql-client \
	&& rm -rf /var/lib/apt/lists/*

RUN useradd --system --create-home --home-dir /var/lib/pleroma --shell /usr/sbin/nologin pleroma \
	&& mkdir -p /opt/pleroma /var/lib/pleroma \
	&& chown -R pleroma:pleroma /opt/pleroma /var/lib/pleroma

USER pleroma

WORKDIR /tmp

RUN git clone --depth 1 --branch "${PleromaRef}" "${PleromaRepo}" /opt/pleroma

RUN perl -0pi -e 's/first_locale = Enum\.at\(locales, 0, Gettext\.get_locale\(\)\)/default_locale = Pleroma.Web.Gettext.locale_or_default(System.get_env("PLEROMA_DEFAULT_LOCALE", Gettext.get_locale()))\n    first_locale = Enum.at(locales, 0, default_locale)/' /opt/pleroma/lib/pleroma/web/plugs/set_locale_plug.ex

RUN perl -0pi -e 's/config :pleroma, :modules, runtime_dir: "instance\/modules"/config :pleroma, :modules, runtime_dir: System.get_env("PLEROMA_MODULES_DIR", "instance\/modules")/' /opt/pleroma/config/config.exs

WORKDIR /opt/pleroma

RUN mix local.hex --force \
	&& mix local.rebar --force \
	&& mix deps.get \
	&& mix compile

RUN mkdir -p /tmp/pleroma-default-config \
	&& cp /opt/pleroma/config/*.exs /tmp/pleroma-default-config/

RUN mkdir -p /opt/pleroma/instance/modules \
	&& chown -R pleroma:pleroma /opt/pleroma/instance

RUN git config --global --add safe.directory /opt/pleroma

COPY --chown=pleroma:pleroma docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
COPY --chown=pleroma:pleroma docker-setup.sh /usr/local/bin/docker-setup.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-setup.sh

USER root

EXPOSE 4000

VOLUME ["/opt/pleroma/config", "/var/lib/pleroma"]

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["mix", "phx.server"]
