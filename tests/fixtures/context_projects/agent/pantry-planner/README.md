# Pantry Planner

**Context mode:** Agent<br>
**Domain:** Local full-stack inventory

## Local build and run

From `tests/fixtures/context_projects` run `npm install` once, then:

```sh
npm run build --workspace @llm-context/pantry-planner
npm run dev --workspace @llm-context/pantry-planner
```

Open `http://127.0.0.1:5183`. This app uses synthetic fixture data.

To start the API and UI together, run `npm run dev:full --workspace @llm-context/pantry-planner`. The API binds to loopback on port 8111.

See `docs/` for product, UX, architecture, and BDD scenario context.
