# packages/report-app

The progress report as an MCP App (RFC 0013): one HTML file that Claude and
ChatGPT draw inline when `save_report` returns. The MCP server serves it as
`ui://topset/report`. README.md explains how it works.

## Rules

- Draw only what the server sends. The app formats numbers; it never computes
  a training figure. New data means a new field in `src/figures.ts` first.
- `report.html` is generated. Edit `src/` and run `pnpm gen`; `verify` fails
  when the file is stale or over 20 KB gzipped.
- Nothing loads from another origin: no CDN, font, image or fetch. The host's
  sandbox would block it.
- Build markup with `html` from `src/html.ts`, which escapes every value. Never
  write a server string into markup any other way.
- Every chart has an accessible label that reads its values, and each mark a
  `data-tip` that names its value on hover. A status colour always has its
  word beside it.
- `load × reps @ RPE`, loads in `figures.units` (pounds when absent) through
  `wholeLoad` and `signedLoad`; `_lb` fields arrive in pounds. Colours come
  from the tokens at the top of `src/styles.css`; the blue accent fill is for
  the one button.
- Keep `src/bridge.ts` to the MCP Apps protocol version it names. A message it
  does not handle is ignored, never guessed at.
- Files under 200 lines, functions under 60.

## Commands

- `pnpm gen`: rebuild `report.html`.
- `pnpm preview`: write a stand-in chat app that plays a fixture; open the
  printed path in a browser.
- `pnpm verify`: typecheck, lint, `gen:check`, tests.
- `pnpm vitest run src/render.test.ts`: one test file.

## Where things live

- `src/figures.ts` the shape of `figures` (zod/mini, since it ships).
- `src/render.ts` the report; `src/charts/` one file per chart.
- `src/bridge.ts` the postMessage bridge; `src/main.ts` wires it to the page;
  `src/tooltip.ts` the hover layer.
- `src/resource.ts` the address, MIME type and metadata the API serves.
- `fixtures/` save_report results: weekly, block, and a thin first week.
- `scripts/build.ts` the bundle; `scripts/preview.ts` the local host.
