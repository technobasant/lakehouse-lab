# MinIO server and mc client, built from the upstream git tags.
#
# MinIO stopped publishing images (Docker Hub minio/minio and minio/mc now
# 404), but the source tags remain. This builds the same releases the compose
# file has always pinned, with the version stamps upstream's own build puts in
# the binary, so `minio --version` and `mc --version` still print the release.
#
#   docker build --target minio -t lakehouse-minio:<release> docker/minio
#   docker build --target mc    -t lakehouse-mc:<release>    docker/minio
#
# Both targets are compiled from source with CGO off. The Go image tracks the
# one upstream's Dockerfile.release uses (go.mod needs 1.24 for MinIO and 1.23
# for mc).

ARG MINIO_RELEASE=RELEASE.2025-09-07T16-13-09Z
ARG MC_RELEASE=RELEASE.2025-08-13T08-35-41Z

FROM golang:1.24-alpine AS build-base
RUN apk add --no-cache git ca-certificates
ENV CGO_ENABLED=0

# --- minio ---------------------------------------------------------------
FROM build-base AS build-minio
ARG MINIO_RELEASE
RUN git clone --quiet --depth 1 --branch "${MINIO_RELEASE}" https://github.com/minio/minio.git /src
WORKDIR /src
# The version stamp is the tag's timestamp in RFC 3339 (RELEASE.2025-09-07T16-13-09Z
# becomes 2025-09-07T16:13:09Z), as upstream's `make hotfix-vars` derives it,
# minus the hotfix suffix.
RUN set -eu; \
    stamp="${MINIO_RELEASE#RELEASE.}"; \
    version="${stamp%%T*}T$(echo "${stamp#*T}" | tr - :)"; \
    ldflags="$(MINIO_RELEASE=RELEASE go run buildscripts/gen-ldflags.go "${version}")"; \
    go build -tags kqueue -trimpath -ldflags "${ldflags}" -o /out/minio . ; \
    /out/minio --version

# --- mc ------------------------------------------------------------------
FROM build-base AS build-mc
ARG MC_RELEASE
RUN git clone --quiet --depth 1 --branch "${MC_RELEASE}" https://github.com/minio/mc.git /src
WORKDIR /src
RUN set -eu; \
    stamp="${MC_RELEASE#RELEASE.}"; \
    version="${stamp%%T*}T$(echo "${stamp#*T}" | tr - :)"; \
    ldflags="$(MC_RELEASE=RELEASE go run buildscripts/gen-ldflags.go "${version}")"; \
    go build -tags kqueue -trimpath -ldflags "${ldflags}" -o /out/mc . ; \
    /out/mc --version

# --- runtime: mc only (the bucket-init job) -------------------------------
FROM alpine:3.22 AS mc
RUN apk add --no-cache ca-certificates
COPY --from=build-mc /out/mc /usr/bin/mc
COPY --from=build-mc /src/LICENSE /licenses/mc-LICENSE
ENV MC_CONFIG_DIR=/tmp/.mc
ENTRYPOINT ["/usr/bin/mc"]

# --- runtime: minio server -------------------------------------------------
# Ships mc (a healthcheck can be `mc ready local`) and curl (or one can be
# `curl -f http://localhost:9000/minio/health/live`), as the official image did.
FROM alpine:3.22 AS minio
RUN apk add --no-cache ca-certificates curl
COPY --from=build-minio /out/minio /usr/bin/minio
COPY --from=build-mc /out/mc /usr/bin/mc
# Upstream's entrypoint: prepends `minio` when the command starts with an
# option, so `command: server /data` works as it does with the official image.
COPY --from=build-minio /src/dockerscripts/docker-entrypoint.sh /usr/bin/docker-entrypoint.sh
COPY --from=build-minio /src/LICENSE /licenses/minio-LICENSE
COPY --from=build-mc /src/LICENSE /licenses/mc-LICENSE
RUN chmod +x /usr/bin/docker-entrypoint.sh
ENV MC_CONFIG_DIR=/tmp/.mc
EXPOSE 9000
VOLUME ["/data"]
ENTRYPOINT ["/usr/bin/docker-entrypoint.sh"]
CMD ["minio"]
