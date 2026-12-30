# Architecture and local API

## UI
React + Vite, with project data in `src/data.js` and design tokens in `src/styles.css`. No external font or image service is needed.

## API contract
Python standard-library server exposes `GET /api/health`, `GET /api/items`, and `POST /api/items`. Vite proxies `/api` to loopback. State is in-memory and resets at process start.

## Local boundaries
Bind to `127.0.0.1`; use synthetic records; no credentials, telemetry, or outbound requests.
