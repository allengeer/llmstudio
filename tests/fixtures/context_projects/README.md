# LLM Studio context projects

Fifteen isolated local project contexts for later BDD work. Each includes a React UI, product brief, design spec, architecture notes, decision log, synthetic records, and domain-specific scenario seeds. The Chat, Code, and Agent folders each contain five projects. Seven projects also include a loopback-only Python API.

## Setup and local commands

Run once from this directory:

```sh
npm install
npm run build:all
npm run test:all
```

Start a frontend with `npm run dev --workspace @llm-context/PROJECT`. Start a project with its API using `npm run dev:full --workspace @llm-context/PROJECT`. Each project README lists its UI and API ports.

## Project groups

- **Chat** — Civic Access, Museum Wayfinding, Garden Co-op, CarePath Intake, Maker Library. These emphasize multi-file context, synthetic research notes, policy, and reference data.
- **Code** — Seed Catalog, TrailCart, Clinic Scheduler, Roster Board, Gallery Kiosk. These emphasize React changes, design fidelity, state handling, and focused regression work.
- **Agent** — Pantry Planner, Solar Monitor, Event Check-in, Repair Café Desk, Field Notes. These include a local Python API and tasks that combine source inspection, docs, local execution, and verification.

`docs/bdd-seeds.md` and the mode-specific task seed files describe candidate scenarios. They are context for future BDD cases, not completed feature files. All data is synthetic. Apps bind to loopback and make no external requests.
