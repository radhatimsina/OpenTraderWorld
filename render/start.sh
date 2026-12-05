#!/bin/sh
# Render entrypoint: starts the Rust core API in the background, then
# runs Caddy in the foreground. If either process exits, the container stops.
set -e

echo "Starting otw-core on 127.0.0.1:${OTW_CORE_PORT:-8080} ..."
OTW_CORE_HOST=127.0.0.1 /app/otw-core &
CORE_PID=$!

# Give the core a moment to bind before Caddy starts accepting traffic
sleep 2

echo "Starting Caddy on port ${PORT:-10000} ..."
caddy run --config /etc/caddy/Caddyfile --adapter caddyfile &
CADDY_PID=$!

# Exit if either process dies
wait -n $CORE_PID $CADDY_PID
EXIT_CODE=$?
echo "A process exited with code $EXIT_CODE — stopping container."
kill $CORE_PID $CADDY_PID 2>/dev/null || true
exit $EXIT_CODE
