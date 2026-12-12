# RFC 0013: The progress report as an MCP App

Status: Accepted (11 Dec 2026).

## Summary

A progress report is most useful where the lifter reads it: in the chat with their own AI, right after the AI has looked at their training. Text alone carries the words, but not the shape of a week: whether a lift is climbing or flat, which muscle groups sit under their target, which days were poor for recovery. Those are read faster and more accurately as charts, and the charts must carry Topset's numbers, not numbers the model typed.

This RFC adds one package, `packages/report-app`, that builds the progress report as an MCP App: a single self-contained HTML document that the MCP server serves as the resource `ui://topset/report`, and that Claude and ChatGPT draw inline when `save_report` returns. The package renders the server's figures with a fixed chart catalog, speaks the MCP Apps bridge itself in about 150 lines instead of shipping the reference SDK, and is bundled by esbuild into a file with a gzipped budget of 20 KB, checked in `verify`.

## Problem

### Charts in a chat are drawn by the model unless the server draws them

Without a UI resource, a chat client shows a tool's text, and any chart is one the model writes itself from that text. The model can misread or round a number on the way, and the chart's look changes with every model and client. The progress reports spec on the design canvas sets one rule: Topset computes every number, flag and chart, and the AI writes only the words. MCP Apps is the standard way for a server to supply that UI: a tool names a `ui://` resource, and the host renders it in a sandboxed iframe with the tool's structured result [[1]](#sources) [[2]](#sources).

### Two chat apps, one standard

Topset's first two AI clients are Claude and ChatGPT. Claude implements MCP Apps directly [[2]](#sources). ChatGPT implements the same standard and keeps its older `window.openai` interface and `openai/*` metadata only as compatibility aliases; its documentation directs new UI to the shared fields [[3]](#sources) [[4]](#sources). One HTML document written to the standard therefore serves both, and a client without MCP Apps falls back to the text every tool already returns [[1]](#sources).

### The sandbox allows nothing the document does not carry

Hosts render the document with a restrictive default Content Security Policy: inline script and style only, no network, no external fonts or images, unless the resource declares origins [[1]](#sources). A report that loads a chart library or a font from a CDN either declares that origin, which reviewers then check against the UI's behaviour [[4]](#sources), or breaks. A document that carries everything inline needs no declared origin at all.

### Size is paid on every report

The host reads the resource before the report can appear, and may cache it [[1]](#sources). The reference View SDK, `@modelcontextprotocol/ext-apps`, publishes its browser build with dependencies at 542 KB, about 129 KB gzipped, because it carries the MCP protocol layer and Zod's full build [[5]](#sources). The report needs a handshake, two notifications, one request and a size message. [RFC 0008](0008-instant.md) sets the expectation that what a lifter sees appears at once; a report that waits on a 129 KB script for a 5 KB job does not.

### Charts that mislead

Graphical perception research ranks the accuracy with which people read quantities: position along a common scale is read most accurately, then length, with angle, area and colour saturation well behind [[6]](#sources) [[7]](#sources). Colour alone also fails readers with colour-vision deficiencies, and accessibility guidelines require that colour is never the only means of conveying information [[8]](#sources).

## Goals

1. **Both chat apps draw it.** The document follows MCP Apps protocol `2026-01-26` and uses no host-specific API it cannot do without. Checked by unit tests of the bridge, and by loading it in the reference host implementation before each release of the protocol version.
2. **One file, nothing loaded from elsewhere.** `report.html` contains its script and styles inline and declares no CSP origins. Checked by `test/fixtures.test.ts` and the API test that reads the resource.
3. **Small.** `report.html` is at most 20 KB gzipped. Checked by `pnpm gen:check` and a test.
4. **Never stale.** `report.html` is generated, committed, and rebuilt by `pnpm gen`; `gen:check` in `verify` fails when it differs from its source ([RFC 0009](0009-monorepo-and-codegen.md)).
5. **Server numbers only.** The app draws `figures` from `save_report`'s structured result and computes no training figure. Every fixture parses with both `SaveReportOutput` from `packages/schema` and this package's `ReportView`.
6. **Readable without colour.** Every chart has an accessible label that reads its values, and every status colour has its word beside it. Checked by render tests.

## Proposal

The parts are ordered by how much of the result depends on them: where the code lives decides what can change independently, the bridge decides whether the report appears at all, the build decides its size, and the chart rules decide whether it reads correctly.

### 1. One package, one generated file

`packages/report-app` holds the source in `src/`, JSON fixtures in `fixtures/`, and the build in `scripts/build.ts`. `pnpm gen` writes `report.html` beside `package.json`; the file is committed, like `openapi.json`, so the API serves it without a build step at deploy. `src/resource.ts` exports the resource address, MIME type `text/html;profile=mcp-app`, its metadata, and a function that reads the file once per process.

The API's only part is `apps/api/src/mcp/reportApp.ts`, which registers the resource on each stateless MCP server. `save_report` declares `_meta.ui.resourceUri` through `REPORT_TOOL_META` when it is registered. A stateless server cannot see a client's MCP Apps capability when it lists tools, so it always declares the app; clients without MCP Apps ignore the metadata [[1]](#sources).

The shape of `figures` lives in this package, in `src/figures.ts`, because `packages/schema` deliberately promises only a JSON object and leaves the shape to the template. When a second package needs it, it moves to `packages/schema` ([RFC 0002](0002-architecture.md), part 3).

### 2. The bridge, written to the specification

The specification states that a View needs no SDK to speak the protocol: it is JSON-RPC 2.0 over `postMessage` [[1]](#sources). `src/bridge.ts` implements the View's side for what the report uses: `ui/initialize` and `ui/notifications/initialized`; `ui/notifications/tool-result`, `tool-cancelled` and `host-context-changed`; `ui/open-link` for the one button; `ui/notifications/size-changed` from a `ResizeObserver`; and answers to `ui/resource-teardown` and `ping`. It takes a port interface, so tests drive it without a browser.

The theme and locale follow the host's context. The report keeps Topset's own colour tokens and type rather than the host's style variables, which the specification makes optional [[1]](#sources), so it looks the same in both chat apps and in the iPhone app.

### 3. Bundled and inlined by esbuild

esbuild bundles `src/main.ts` and minifies `src/styles.css`; the build script inlines both into one document [[9]](#sources). esbuild is a single pinned development dependency with no runtime part, and its output is deterministic for a given version, which `gen:check` needs. Parsing uses `zod/mini`, Zod's tree-shakable build, imported as a namespace so the bundler keeps only what is used [[10]](#sources), and set to `jitless` because the host's CSP forbids `eval`. The budget of 20 KB gzipped leaves room above the current file for the block review's later sections.

### 4. A fixed chart catalog

The charts are those on the canvas spec: stat tiles, e1RM sparklines, hard-set bars against target bands, a readiness strip or grid, strength change on one shared axis, and sets by week. Each encodes its main quantity as position or length on a common scale, the most accurate channels [[6]](#sources) [[7]](#sources). Status colours always carry their word ("Low", "Take it steady", "Stall") [[8]](#sources). Under three exposures a sparkline draws dots without a line, and the reason is stated, rather than implying a trend. The accent fill appears once, on Open in Topset.

## Research

### Sources

1. [SEP-1865: MCP Apps, specification 2026-01-26](https://github.com/modelcontextprotocol/ext-apps/blob/main/specification/2026-01-26/apps.mdx). Official specification.
2. [MCP Apps announcement, January 2026](https://blog.modelcontextprotocol.io/posts/2026-01-26-mcp-apps/). Engineering report from the protocol's maintainers; lists Claude and ChatGPT as hosts.
3. [MCP Apps in ChatGPT](https://developers.openai.com/apps-sdk/mcp-apps-in-chatgpt). Official documentation.
4. [Add UI to your MCP server (ChatGPT)](https://developers.openai.com/plugins/build/chatgpt-ui). Official documentation; CSP review and domain metadata for submission.
5. [@modelcontextprotocol/ext-apps 2.0.4 on npm](https://www.npmjs.com/package/@modelcontextprotocol/ext-apps). Official reference SDK; sizes are those of its published `dist/src/app-with-deps.js`.
6. [Cleveland and McGill 1984, Graphical Perception](https://doi.org/10.1080/01621459.1984.10478080). Peer-reviewed, Journal of the American Statistical Association.
7. [Heer and Bostock 2010, Crowdsourcing Graphical Perception](https://homes.cs.washington.edu/~jheer/files/2010-MTurk-CHI.pdf). Peer-reviewed, CHI 2010; replicates source 6 at scale.
8. [WCAG 2.2, Success Criterion 1.4.1 Use of Color](https://www.w3.org/TR/WCAG22/#use-of-color). Official W3C recommendation.
9. [esbuild documentation](https://esbuild.github.io/). Official documentation.
10. [Zod Mini](https://zod.dev/packages/mini). Official documentation.

### What we learned

1. Claude and ChatGPT both render MCP Apps from one `ui://` resource with MIME type `text/html;profile=mcp-app`; ChatGPT's own fields are aliases kept for older apps [[1]](#sources) [[2]](#sources) [[3]](#sources).
2. Without declared origins the document can load nothing from the network, and declared origins are reviewed against behaviour [[1]](#sources) [[4]](#sources).
3. ChatGPT requires `_meta.ui.domain` when an app with UI is submitted to its directory [[4]](#sources). Topset is a custom connector until then, so this RFC sets no domain; it is added with the production domain.
4. The protocol is small enough that the specification shows a View without an SDK [[1]](#sources); the reference SDK's browser build is about 129 KB gzipped [[5]](#sources).
5. Position and length on a common scale are read most accurately [[6]](#sources) [[7]](#sources), and colour must not be the only signal [[8]](#sources).

## Alternatives considered

**The reference SDK, `@modelcontextprotocol/ext-apps`.** Its best case is that it tracks each protocol revision and handles messages the report does not use yet. It costs about 129 KB gzipped against 15 KB for the whole report, and the report uses five messages. The bridge is tested against the specification's message shapes, and the reference host is the check before moving to a new protocol version. If the report grows to call tools from the View, the SDK is the first thing to reconsider.

**A chart library such as D3 or a React component kit.** Their best case is breadth and interaction. The catalog is six fixed charts that are rectangles, lines and dots; a library adds tens of kilobytes and a framework to keep current, for charts that fit in a few hundred lines of SVG and CSS.

**Building at deploy instead of committing `report.html`.** It keeps a generated file out of review. It also puts a bundler on the production path and makes the served file differ from the reviewed one; the repository already commits generated contracts for the same reason ([RFC 0009](0009-monorepo-and-codegen.md)).

**The app inside `apps/api`.** It saves a package. The API's folders are layers of a server; browser code, a bundler and fixtures do not fit any of them, and keeping them apart lets the report change without touching the server.

**No UI, text only.** The fallback already exists. It leaves charts to the model, which breaks the rule that Topset owns every number.

## Tradeoffs and risks

- **Hosts differ in practice.** The specification is young, and a host may lag it. The report draws a frame before the result arrives, and reads ChatGPT's `window.openai.toolOutput` when present, so it degrades to an empty frame rather than an error. The milestone 2 check in Claude and ChatGPT is the test that matters.
- **The bridge is ours to keep current.** A protocol revision means editing `src/bridge.ts`. The version is one constant, and the bridge's tests name each message.
- **Custom URL schemes.** Open in Topset opens `topset://` links, which a desktop browser cannot open. When the production domain exists, the server can send a universal link instead, with no change to the app.
- **Revisit** if the report needs to call tools from the View, if a third chat client needs host-specific code, or if the file passes its budget.
