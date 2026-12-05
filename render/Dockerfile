# OpenTraderWorld — single-container build for Render.com
#
# Builds the WASM script engine, the Svelte frontend, and the Rust core in
# separate stages, then assembles them all into a Caddy-based runtime image.
# Caddy listens on $PORT (Render sets this automatically, default 10000),
# serves the SPA from /www, and proxies /api/* to the core running on 8080.
#
# Build context must be the repo root:
#   docker build -f render/Dockerfile .

# ── Stage 1: Compile the script engine to WebAssembly ────────────────────────
FROM rust:1-slim AS wasm

RUN rustup target add wasm32-unknown-unknown && \
    apt-get update && apt-get install -y --no-install-recommends ca-certificates && \
    rm -rf /var/lib/apt/lists/*

COPY core /core
COPY frontend/scripts/build-wasm.sh /build-wasm.sh

RUN sh /build-wasm.sh /core /out

# ── Stage 2: Build the Svelte / SvelteKit static frontend ────────────────────
FROM node:26-slim AS frontend

WORKDIR /build
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci

COPY frontend/ .
COPY --from=wasm /out src/lib/script/wasm
RUN npm run build

# ── Stage 3: Compile the Rust API core ───────────────────────────────────────
FROM rust:1-slim AS core-builder

WORKDIR /build
COPY core/ .
RUN cargo build --release --bin otw-core && \
    cp target/release/otw-core /otw-core

# ── Stage 4: Runtime — Caddy + static assets + core binary ───────────────────
# caddy:2 is Debian-based so it shares glibc with the Rust build above.
FROM caddy:2 AS runtime

# Copy in all build artefacts
COPY --from=core-builder /otw-core          /app/otw-core
COPY --from=frontend     /build/build        /www
COPY render/Caddyfile                        /etc/caddy/Caddyfile
COPY render/start.sh                         /start.sh

RUN chmod +x /start.sh /app/otw-core && \
    mkdir -p /data/uploads

# Render routes external traffic to $PORT. Caddy binds to it via the Caddyfile.
EXPOSE 10000

CMD ["/start.sh"]
