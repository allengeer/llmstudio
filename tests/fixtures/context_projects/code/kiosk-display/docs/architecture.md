# Architecture and local API

## UI
React + Vite, with project data in `src/data.js` and design tokens in `src/styles.css`. No external font or image service is needed.

## API contract
This context project is frontend-only. The brief mentions a future service boundary, but the runnable prototype uses local fixture data.

## Local boundaries
Bind to `127.0.0.1`; use synthetic records; no credentials, telemetry, or outbound requests.
