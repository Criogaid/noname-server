# Noname Server Docker Image

[![Update Docker Image](https://github.com/Criogaid/noname-server/actions/workflows/update-docker-image.yml/badge.svg)](https://github.com/Criogaid/noname-server/actions/workflows/update-docker-image.yml)

A small, source-built container for the official [Noname](https://github.com/libnoname/noname) online WebSocket server.

## Scope

This image runs the maintained upstream `packages/server` component. It provides the multiplayer lobby and room relay only; it does not include the browser game or client assets.

> **Migration notice:** current upstream uses port `8082`. Older `criogaid/noname-server` images used the legacy `game/server.js` implementation on port `8080`.

## Supported Platforms

- `linux/amd64`
- `linux/arm64`
- `linux/arm/v7`

The amd64 and arm64 images build on native GitHub runners. ARMv7 builds on an ARM64 runner with QEMU validation.

## Quick Start

```bash
docker run -d \
  --name noname-server \
  --restart unless-stopped \
  -p 8082:8082 \
  criogaid/noname-server:latest
```

Connect from Noname using:

```text
YOUR_SERVER_ADDRESS:8082
```

The server stores lobby and room state in memory, so no persistent volume is required.

## Docker Compose

```yaml
services:
  noname-server:
    image: criogaid/noname-server:latest
    container_name: noname-server
    restart: unless-stopped
    ports:
      - "8082:8082"
    environment:
      PORT: "8082"
    security_opt:
      - no-new-privileges:true
    cap_drop:
      - ALL
```

Start it with:

```bash
docker compose up -d
```

## Custom Port

The upstream server reads the `PORT` environment variable:

```bash
docker run -d \
  --name noname-server \
  --restart unless-stopped \
  -e PORT=9000 \
  -p 9000:9000 \
  criogaid/noname-server:latest
```

When using a reverse proxy, enable WebSocket upgrade forwarding.

## Health Check

The image includes a TCP health check for the configured `PORT`:

```bash
docker inspect --format '{{.State.Health.Status}}' noname-server
```

The process runs as the unprivileged `node` user and handles `SIGINT` and `SIGTERM` gracefully.

## Image Tags

- `latest`: latest supported stable Noname release
- `1.x.x[.x...]`: version matching the upstream release without its leading `v`

For example, upstream `v1.11.5.1` is published as:

```bash
docker pull criogaid/noname-server:1.11.5.1
```

## Automated Builds

GitHub Actions checks upstream releases daily. It accepts stable tags matching `vN.N[.N...]`, ignores unrelated releases such as `chromium91-client`, and publishes only when:

- a newer upstream version exists;
- the version and `latest` manifests differ;
- the published platform set is incomplete; or
- a maintainer manually enables `force_rebuild`.

Each platform is first pushed by immutable digest. The workflow validates all three digests and the exact platform set before atomically publishing the version tag and `latest`.

The workflow expects these repository secrets:

- `DOCKER_USERNAME`
- `DOCKER_PASSWORD`

## Local Build

```bash
docker build \
  --build-arg NONAME_TAG=v1.11.5.1 \
  --build-arg NONAME_VERSION=1.11.5.1 \
  --build-arg NONAME_REVISION=9bee93e6806c25881c325b803139630c9c187ae0 \
  -t noname-server:local .
```

The Dockerfile fetches `packages/server` by the release's verified 40-character commit SHA and uses its checked-in pnpm lockfile. The release tag is retained as image metadata.

## Source and License

- Wrapper source: <https://github.com/Criogaid/noname-server>
- Upstream source: <https://github.com/libnoname/noname>
- Upstream server: <https://github.com/libnoname/noname/tree/main/packages/server>

This repository is distributed under GPL-3.0. Each image records its exact upstream tag and commit in OCI labels, and the corresponding source remains available from the linked public repositories.
