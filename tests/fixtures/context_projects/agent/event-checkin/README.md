# Event Check-in

**Context mode:** Agent<br>
**Domain:** Local full-stack registration

## Local build and run

From `tests/fixtures/context_projects` run `npm install` once, then:

```sh
npm run build --workspace @llm-context/event-checkin
npm run dev --workspace @llm-context/event-checkin
```

Open `http://127.0.0.1:5185`. This app uses synthetic fixture data.

To start the API and UI together, run `npm run dev:full --workspace @llm-context/event-checkin`. The API binds to loopback on port 8113.

See `docs/` for product, UX, architecture, and BDD scenario context.
