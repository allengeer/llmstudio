# Field Notes

**Context mode:** Agent<br>
**Domain:** Local full-stack research tool

## Local build and run

From `tests/fixtures/context_projects` run `npm install` once, then:

```sh
npm run build --workspace @llm-context/field-notes
npm run dev --workspace @llm-context/field-notes
```

Open `http://127.0.0.1:5187`. This app uses synthetic fixture data.

To start the API and UI together, run `npm run dev:full --workspace @llm-context/field-notes`. The API binds to loopback on port 8115.

See `docs/` for product, UX, architecture, and BDD scenario context.
