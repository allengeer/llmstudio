# Clinic Scheduler

**Context mode:** Code<br>
**Domain:** React scheduling UI + API

## Local build and run

From `tests/fixtures/context_projects` run `npm install` once, then:

```sh
npm run build --workspace @llm-context/clinic-scheduler
npm run dev --workspace @llm-context/clinic-scheduler
```

Open `http://127.0.0.1:5180`. This app uses synthetic fixture data.

To start the API and UI together, run `npm run dev:full --workspace @llm-context/clinic-scheduler`. The API binds to loopback on port 8108.

See `docs/` for product, UX, architecture, and BDD scenario context.
