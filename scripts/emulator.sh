#!/usr/bin/env bash
# Build, start and stop the AWS Emulator container. Usage: scripts/emulator.sh build|up|down
# The emulator is for local/CI experiments only: it is not production and not for security testing.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
image="${EMULATOR_IMAGE:-awstf-aws-emulator}"
name="${EMULATOR_CONTAINER:-awstf-emulator}"
port=9297
ca_dir="$root/.emulator"

case "${1:-}" in
  build)
    docker build -t "$image" "$root/emulator"
    ;;
  up)
    # Published on loopback only: the emulator accepts any credentials (-a off).
    docker run -d --name "$name" --memory=2g -e EMULATOR_TELEMETRY=off -p "127.0.0.1:${port}:${port}" "$image" -p "$port" -a off >/dev/null
    for _ in $(seq 1 60); do
      if curl -fsk "https://127.0.0.1:${port}/__admin/health" >/dev/null 2>&1; then
        mkdir -p "$ca_dir"
        # The self-signed certificate is regenerated on every start, so the CA is copied each time.
        docker cp "$name:/home/emulator/.aws/emulator/${port}/ca.pem" "$ca_dir/ca.pem"
        echo "emulator healthy at https://127.0.0.1:${port}"
        exit 0
      fi
      sleep 2
    done
    echo "emulator did not become healthy; last logs:" >&2
    docker logs --tail=50 "$name" >&2
    exit 1
    ;;
  down)
    docker rm -f "$name" >/dev/null
    ;;
  *)
    echo "usage: $0 build|up|down" >&2
    exit 2
    ;;
esac
