# syntax=docker/dockerfile:1.7

ARG NODE_VERSION=22-alpine

FROM node:${NODE_VERSION} AS base

ARG NONAME_REVISION=9bee93e6806c25881c325b803139630c9c187ae0
ENV PNPM_HOME=/pnpm \
    PATH=/pnpm:$PATH
WORKDIR /app

# 仅拉取上游独立联机服务器，避免把完整客户端素材带入构建上下文。
ADD https://github.com/libnoname/noname.git#${NONAME_REVISION}:packages/server /app
RUN corepack enable \
    && corepack prepare pnpm@10 --activate

FROM base AS prod-deps
RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
    pnpm install --prod --frozen-lockfile --config.confirm-modules-purge=false

FROM base AS build
RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
    pnpm install --frozen-lockfile --config.confirm-modules-purge=false \
    && pnpm run build

FROM node:${NODE_VERSION}

ARG NONAME_TAG=v1.11.5.1
ARG NONAME_VERSION=1.11.5.1
ARG NONAME_REVISION=9bee93e6806c25881c325b803139630c9c187ae0

LABEL org.opencontainers.image.title="Noname Server" \
      org.opencontainers.image.description="Multi-architecture container for the Noname WebSocket server" \
      org.opencontainers.image.source="https://github.com/Criogaid/noname-server" \
      org.opencontainers.image.url="https://hub.docker.com/r/criogaid/noname-server" \
      org.opencontainers.image.licenses="GPL-3.0" \
      org.opencontainers.image.version="${NONAME_VERSION}" \
      io.github.criogaid.noname.upstream="https://github.com/libnoname/noname/tree/${NONAME_TAG}" \
      io.github.criogaid.noname.revision="${NONAME_REVISION}"

ENV NODE_ENV=production \
    PORT=8082
WORKDIR /app

COPY --from=prod-deps --chown=node:node /app/node_modules /app/node_modules
COPY --from=build --chown=node:node /app/dist /app/dist
COPY LICENSE /usr/share/licenses/noname/LICENSE

# 在目标平台执行一次 Node，ARMv7 构建由此验证 QEMU/runtime 可用性。
RUN node --version

USER node
EXPOSE 8082
STOPSIGNAL SIGTERM

HEALTHCHECK --interval=10s --timeout=10s --start-period=3s --retries=3 \
    CMD ["node", "-e", "const net=require('node:net');const socket=net.connect(Number(process.env.PORT)||8082,'127.0.0.1');socket.once('connect',()=>socket.end());socket.once('error',()=>process.exit(1));setTimeout(()=>process.exit(1),2000).unref()"]

CMD ["node", "dist/cli.js"]
