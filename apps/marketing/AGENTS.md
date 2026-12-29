# apps/marketing

gettopset.app: one page that says what Topset is and takes an email for the
day it's out. Next.js builds it to plain files (`output: "export"`) that
Railway serves from its CDN, so there is no server here and nothing to keep up.

## Rules

- The page looks like the app because it is drawn from it: colours, corners and
  number styles come from `src/app/tokens.css`, which `pnpm gen` writes from
  `packages/tokens/tokens.json`. Never write a colour in a stylesheet.
- `src/app/` holds the routes, `src/sections/` one file for each part of the
  page in the order `page.tsx` names them, and `src/parts/` what sections
  share. Imports point that way only; lint fails on the reverse.
- Styles sit beside their component in a CSS Module. The page's widths and its
  one breakpoint are set in `src/app/globals.css`.
- A section is a server component. Only the email form runs in the browser
  (`"use client"`); add another only when a visitor has to change something.
- Pictures are WebP in `src/pictures/`, shown through `src/parts/picture.tsx`,
  which gives each its size and its words. They show the app's own screens and
  cards with made-up lifters, never a real person's training.
- Say only what the app does today. No praise, user count or press that
  doesn't exist, and nobody's name behind Topset.
- Nothing here tracks anyone: no analytics, cookies or outside scripts.
  `public/_headers` allows this site and the API, and a new address needs it.
- The email goes to the API (`src/parts/joinList.ts`), which keeps the list; a link's
  `?from=` is all that is kept about where someone came from.
- What the page weighs is budgeted in `perf-budgets.json` (`site_scripts`,
  `site_pictures`). A new picture replaces one or is made smaller.

## Commands

- `pnpm dev:site` from the root: the page on port 3100, reloading as you edit.
- `pnpm verify`: types, Oxlint, Stylelint, the build, then the tests, which
  read the built files in `out/`.
- Look at the page at 1440, 1024, 768 and 390 pixels wide before you call a
  change to it finished. No test sees how it looks.
