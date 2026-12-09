# postgis-vector

postgresql,postgis docker container with pgvector added

[![Build Status](https://github.com/payloadcms/postgis-vector/actions/workflows/build.yml/badge.svg)](https://github.com/payloadcms/postgis-vector/actions)

```bash
podman pull ghcr.io/payloadcms/postgis-vector:latest
```

## What's inside

| Component  | Version | Source                                                                                    |
| ---------- | ------- | ----------------------------------------------------------------------------------------- |
| PostgreSQL | 17.12   | [`postgres:17-bookworm`](https://hub.docker.com/_/postgres) (latest 17.x at build time)   |
| PostGIS    | 3.7.0   | [PGDG apt repo](https://wiki.postgresql.org/wiki/Apt) (latest 3.x at build time)          |
| pgvector   | 1.0.0   | Built from source, pinned via `PG_VECTOR_VERSION` in the [Dockerfile](./Dockerfile)       |

Images are published for `linux/amd64` and `linux/arm64`.

The extensions are installed, but none are created on init. Create the ones you need with `CREATE EXTENSION` (or let your app do it, e.g. Payload's Postgres adapter creates everything listed in its `extensions` option, and `postgis` automatically when you use point fields). PostGIS in particular isn't created automatically, to prevent "You're about to delete spatial_ref_sys table" drizzle schema prompts on first run.

## Build

```sh
podman build -t postgis-vector .
```

## Minimal Run

```sh
podman run -it --name postgis-vector -e POSTGRES_PASSWORD=mysecretpassword -d postgis-vector
podman exec -it postgis-vector bash

##
# To verify extensions installed
##
$ su - postgres
$ psql
postgres=# \dx

                 List of installed extensions
  Name   | Version |   Schema   |         Description
---------+---------+------------+------------------------------
 plpgsql | 1.0     | pg_catalog | PL/pgSQL procedural language
(1 row)

##
# To enable pgvector, PostGIS (and the other bundled extensions listed below)
##
postgres=# CREATE EXTENSION vector;
postgres=# CREATE EXTENSION postgis;

##
# To list the bundled extensions and their versions
##
postgres=# SELECT name, default_version, installed_version, comment FROM pg_available_extensions
             WHERE name IN ('plpgsql', 'vector', 'postgis', 'postgis_raster', 'postgis_topology', 'postgis_sfcgal',
                            'fuzzystrmatch', 'postgis_tiger_geocoder', 'address_standardizer', 'address_standardizer_data_us')
             ORDER BY installed_version IS NULL, name;

             name             | default_version | installed_version |                               comment
------------------------------+-----------------+-------------------+----------------------------------------------------------------------
 plpgsql                      | 1.0             | 1.0               | PL/pgSQL procedural language
 address_standardizer         | 3.7             |                   | Parse addresses into constituent elements (street name, number, etc)
 address_standardizer_data_us | 3.7             |                   | Address Standardizer US dataset example
 fuzzystrmatch                | 1.2             |                   | determine similarities and distance between strings
 postgis                      | 3.7.0           |                   | PostGIS geometry and geography spatial types and functions
 postgis_raster               | 3.7.0           |                   | PostGIS raster types and functions
 postgis_sfcgal               | 3.7.0           |                   | PostGIS SFCGAL functions
 postgis_tiger_geocoder       | 2025.2          |                   | PostGIS tiger geocoder and reverse geocoder
 postgis_topology             | 3.7.0           |                   | PostGIS topology spatial types and functions
 vector                       | 1.0.0           |                   | vector data type and ivfflat and hnsw access methods
(10 rows)

##
# To list all available extensions
##
postgres=# select * from pg_available_extensions;

```

## Upgrading an existing database

If you reuse a data volume created by an older image, its extensions stay at their old versions until you update them in each database that uses them:

```sql
-- Since PostGIS 3.7, the tiger geocoder is a separate project that can't be upgraded from older PostGIS versions
-- (e.g. 3.5.3). Drop it first and re-create it afterwards if you need it (CREATE EXTENSION postgis_tiger_geocoder;)
DROP EXTENSION IF EXISTS postgis_tiger_geocoder;

ALTER EXTENSION vector UPDATE;       -- only if pgvector is installed
SELECT postgis_extensions_upgrade(); -- only if PostGIS is installed
```
