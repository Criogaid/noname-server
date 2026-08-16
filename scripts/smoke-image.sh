#!/bin/bash

set -euo pipefail

image=${1:?Usage: smoke-image.sh IMAGE [PLATFORM]}
platform=${2:-}
container="noname-server-smoke-$$"

cleanup() {
    docker rm -f "$container" >/dev/null 2>&1 || true
}
trap cleanup EXIT

run_args=(docker run -d --name "$container")
if [ -n "$platform" ]; then
    run_args+=(--platform "$platform")
fi
"${run_args[@]}" "$image" >/dev/null

for _ in {1..30}; do
    if [ "$(docker inspect --format '{{.State.Health.Status}}' "$container")" = healthy ]; then
        break
    fi
    if [ "$(docker inspect --format '{{.State.Running}}' "$container")" != true ]; then
        docker logs "$container"
        exit 1
    fi
    sleep 1
done

if [ "$(docker inspect --format '{{.State.Health.Status}}' "$container")" != healthy ]; then
    docker logs "$container"
    echo 'Container did not become healthy' >&2
    exit 1
fi

if [ "$(docker exec "$container" id -u)" = 0 ]; then
    echo 'Container is running as root' >&2
    exit 1
fi

docker exec "$container" node --input-type=module -e '
import WebSocket from "ws";
const timer = setTimeout(() => process.exit(1), 5000);
const socket = new WebSocket(`ws://127.0.0.1:${process.env.PORT || 8082}`);
socket.once("error", error => {
  console.error(error);
  process.exit(1);
});
socket.once("message", data => {
  const message = JSON.parse(data.toString());
  if (message[0] !== "roomlist") process.exit(1);
  clearTimeout(timer);
  socket.close();
});
socket.once("close", () => process.exit(0));
'

docker stop --time 10 "$container" >/dev/null
if [ "$(docker inspect --format '{{.State.ExitCode}}' "$container")" != 0 ]; then
    docker logs "$container"
    echo 'Container did not stop cleanly' >&2
    exit 1
fi

echo "Smoke test passed: $image${platform:+ ($platform)}"
