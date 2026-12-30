# TrailCart

**Context mode:** Code<br>
**Domain:** React commerce UI + API

## Local build and run

From `tests/fixtures/context_projects` run `npm install` once, then:

```sh
npm run build --workspace @llm-context/trailcart
npm run dev --workspace @llm-context/trailcart
```

Open `http://127.0.0.1:5179`. This app uses synthetic fixture data.

To start the API and UI together, run `npm run dev:full --workspace @llm-context/trailcart`. The API binds to loopback on port 8107.

See `docs/` for product, UX, architecture, and BDD scenario context.
