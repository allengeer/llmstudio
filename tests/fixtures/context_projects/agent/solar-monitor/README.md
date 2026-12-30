# Solar Monitor

**Context mode:** Agent<br>
**Domain:** Local full-stack dashboard

## Local build and run

From `tests/fixtures/context_projects` run `npm install` once, then:

```sh
npm run build --workspace @llm-context/solar-monitor
npm run dev --workspace @llm-context/solar-monitor
```

Open `http://127.0.0.1:5184`. This app uses synthetic fixture data.

To start the API and UI together, run `npm run dev:full --workspace @llm-context/solar-monitor`. The API binds to loopback on port 8112.

See `docs/` for product, UX, architecture, and BDD scenario context.
