# Topset

A strength-training log for iPhone, with an API and MCP server so your own AI
can read your training and suggest programs.

This is a monorepo. The iPhone app and the backend will live in `apps/`;
shared code lives in `packages/`.

| Package                                  | What it is                                                     |
| ---------------------------------------- | -------------------------------------------------------------- |
| [`packages/training`](packages/training) | Training math: e1RM, hard sets, volume, readiness, progression |
| [`packages/catalog`](packages/catalog)   | The seed catalog of 332 exercises                              |
| [`packages/schema`](packages/schema)     | The Zod contract for every entity and MCP tool                 |
| [`scripts`](scripts)                     | Repository checks run by `pnpm verify` and `pnpm check <file>` |

## Getting started

Needs Node 24 (see `.nvmrc`) and Python 3 for the catalog check.

```sh
nvm use
corepack enable
pnpm install
pnpm verify
```

Agents: start with [AGENTS.md](AGENTS.md).
