# syntax=docker/dockerfile:1

# ---- Hugo and Dart Sass ----
FROM debian:bookworm-slim AS hugo

ARG HUGO_VERSION=0.171.1
ARG DART_SASS_VERSION=1.108.2
ARG TARGETARCH

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    case "${TARGETARCH:-amd64}" in \
      amd64) hugo_arch=amd64; sass_arch=x64 ;; \
      arm64) hugo_arch=arm64; sass_arch=arm64 ;; \
      *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}/hugo_${HUGO_VERSION}_linux-${hugo_arch}.tar.gz" \
      | tar -xz -C /usr/local/bin hugo; \
    curl -fsSL "https://github.com/sass/dart-sass/releases/download/${DART_SASS_VERSION}/dart-sass-${DART_SASS_VERSION}-linux-${sass_arch}.tar.gz" \
      | tar -xz -C /opt; \
    ln -s /opt/dart-sass/sass /usr/local/bin/sass; \
    hugo version; sass --version

# ---- Build the site ----
FROM hugo AS build

WORKDIR /src
COPY . .
RUN hugo --gc --destination /public

# ---- Serve it with static-web-server ----
FROM ghcr.io/static-web-server/static-web-server:2

ENV SERVER_ROOT=/public \
    SERVER_PORT=8080 \
    SERVER_HEALTH=true

COPY --from=build /public /public

EXPOSE 8080
