ARG PG_MAJOR=17
ARG POSTGIS_MAJOR=3
ARG PG_VECTOR_VERSION=1.0.0
# Official postgres image (multi-arch). Floats on the latest $PG_MAJOR minor release at build time.
# PostGIS is installed from the PGDG apt repo, like the official postgis/postgis image does.
# See https://github.com/postgis/docker-postgis/issues/216 for why we don't use postgis/postgis (no arm64).
FROM postgres:$PG_MAJOR-bookworm
ARG PG_MAJOR
ARG POSTGIS_MAJOR
ARG PG_VECTOR_VERSION

LABEL org.opencontainers.image.title="postgis-vector" \
      org.opencontainers.image.description="postgresql+postgis container with pgvector added" \
      org.opencontainers.image.vendor="Payload" \
      org.opencontainers.image.authors="Payload <dev@payloadcms.com>" \
      org.opencontainers.image.version="17-8.0" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.url="https://github.com/payloadcms/postgis-vector" \
      org.opencontainers.image.source="https://github.com/payloadcms/postgis-vector"

RUN apt-get update \
  && apt-mark hold locales \
  && apt-get install -qq -y --no-install-recommends \
  # ca-certificates: for git clone and accessing remote raster files (https://github.com/postgis/docker-postgis/issues/307)
  ca-certificates \
  postgresql-$PG_MAJOR-postgis-$POSTGIS_MAJOR \
  postgresql-$PG_MAJOR-postgis-$POSTGIS_MAJOR-scripts \
  # Split out of PostGIS in 3.7 into separate projects/packages; installed to keep parity with PostGIS < 3.7 images
  postgresql-$PG_MAJOR-postgis-tiger-geocoder \
  postgresql-$PG_MAJOR-address-standardizer \
  build-essential \
  git \
  # Headers must match the server's exact minor version, as minor releases can change the extension ABI (e.g. 17.12)
  postgresql-server-dev-$PG_MAJOR="$PG_VERSION" \
  && git clone --depth 1 --branch v"${PG_VECTOR_VERSION}" https://github.com/pgvector/pgvector.git /tmp/pgvector \
  # pgvector >= 1.0 compiles for portability by default (with runtime CPU dispatch), so the image
  # works on any amd64/arm64 CPU, not just the one of the CI machine that built it
  && cd /tmp/pgvector \
  && make \
  && make install \
  && cd / \
  && rm -rf /tmp/pgvector \
  && apt-get remove -y build-essential git postgresql-server-dev-$PG_MAJOR \
  && apt-get autoremove -y \
  && apt-get clean \
  && apt-mark unhold locales \
  && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Only the vector extension is created on init. The postgis extension is intentionally not created automatically,
# to prevent "You're about to delete spatial_ref_sys table with 8500 items" drizzle schema prompts on first run
COPY ./initdb-extensions.sh /docker-entrypoint-initdb.d/20_extensions.sh
