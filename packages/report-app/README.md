# @topset/report-app

The weekly check-in and block review, drawn inside the chat. When an AI calls
`save_report`, the MCP server returns Topset's figures for the period, and a
chat app that supports MCP Apps (Claude, ChatGPT) loads this app in a sandboxed
frame and draws them: stat tiles, e1RM sparklines, hard sets against target
ranges, readiness by day, strength change and sets by week. A chat app without
MCP Apps shows the text reply instead. See RFC 0013 for the decisions.

```
save_report (API) ──► structuredContent { report, figures, app_link }
                            │
ui://topset/report ──► report.html in an iframe ──► draws the figures
```

## How a report appears

1. The chat app reads `ui://topset/report` once (it may cache it) and opens
   it in a sandboxed iframe.
2. The app sends `ui/initialize`; the host answers with its theme and locale.
3. The host sends `ui/notifications/tool-result` with save_report's result.
   The app parses it with `ReportView` and draws it.
4. The app reports its height with `ui/notifications/size-changed`, so the
   chat sizes the frame to fit. Open in Topset sends `ui/open-link`.

## Building

`pnpm gen` bundles `src/main.ts` with esbuild, minifies `src/styles.css`, and
writes both inline into `report.html`, which is committed. About 15 KB
gzipped; the budget is 20 KB.

## Seeing it

`pnpm preview` writes a page that stands in for the chat app and plays a
fixture through the real handshake. Add `?fixture=block&theme=dark&width=380`
to the printed path to switch report, theme or width.

## What it looks like

Weekly check-in, light and dark, then a block review, at a desktop chat's
width. Rebuild these from `pnpm preview` when the design changes.

![Weekly check-in in light mode: four stat tiles, three lifts with e1RM sparklines, hard sets against target ranges, a week of readiness, and the proposed change with Open in Topset.](screenshots/weekly-light.webp)
![The same weekly check-in in dark mode.](screenshots/weekly-dark.webp)
![Block review in dark mode: e1RM change for six lifts on one axis, hard sets a week, sets by week with a missed session and a deload, and eight weeks of readiness.](screenshots/block-dark.webp)
