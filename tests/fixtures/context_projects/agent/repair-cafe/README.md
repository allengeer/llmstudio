# Repair Café Desk

**Context mode:** Agent<br>
**Domain:** Local full-stack service queue

## Local build and run

From `tests/fixtures/context_projects` run `npm install` once, then:

```sh
npm run build --workspace @llm-context/repair-cafe
npm run dev --workspace @llm-context/repair-cafe
```

Open `http://127.0.0.1:5186`. This app uses synthetic fixture data.

To start the API and UI together, run `npm run dev:full --workspace @llm-context/repair-cafe`. The API binds to loopback on port 8114.

See `docs/` for product, UX, architecture, and BDD scenario context.
