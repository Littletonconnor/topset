# apps/marketing

gettopset.app: a home page that says what Topset is, a page that lists its
programs and one for each, and the same for eight big lifts, each of which opens with a calculator.
Each takes an email for the day Topset is out. Next.js builds it to plain files (`output: "export"`) that
Railway serves from its CDN, so there is no server here and nothing to keep up.

## Rules

- The page looks like the app because it is drawn from it: colours, corners and
  number styles come from `src/app/tokens.css`, which `pnpm gen` writes from
  `packages/tokens/tokens.json`. Never write a colour in a stylesheet.
- `src/app/` holds the routes, `src/sections/` one file for each part of a
  page in the order its `page.tsx` names them, and `src/parts/` what sections
  share. Imports point that way only; lint fails on the reverse.
- Styles sit beside their component in a CSS Module. The page's widths and its
  one breakpoint are set in `src/app/globals.css`.
- A section is a server component. Only the email form, the menu on a phone, the switches, the
  calculator, the set you can tap, the tug of war, the program finder and the program builder run in the browser (`"use client"`); add another only when a
  visitor has to change something.
- Program and lift pages are written from the app's own files: programs, lifts and
  coaching through `src/parts/catalog.ts`, weights through `@topset/training`. A
  new program needs its words in `src/parts/programWords.json` (what people type
  to find it, a lead, two questions); the build stops without them. `catalog.ts` is
  for server components only, so the catalog never reaches a browser. It also needs its
  poster, `public/pictures/posters/<program id>.webp`: one lifter, words left to the page.
- A lift gets a page only when many people look it up and the page does something
  for them, never one per exercise: Google treats those as spam.
- Pictures are AVIF or WebP, whichever is smaller, in `src/pictures/`, shown through `src/parts/picture.tsx`,
  which gives each its size and its words. A picture named by an exercise is in
  `public/pictures/`, found through `src/parts/drawings.ts`; a lift that stands for a day in the
  program finder needs one in `public/pictures/stand/`, and a test names any that is missing. They show the app's own screens and
  cards with made-up lifters, never a real person's training.
- A big picture is a `Scene` (`src/parts/scene.tsx`): the land is a picture, and the words,
  weights and plates on it are HTML. What moves follows the scroll in CSS and is
  finished without it, for Reduce Motion and older browsers.
- Say only what the app does today. No praise, user count or press that
  doesn't exist, and nobody's name behind Topset.
- Nothing here tracks anyone: no analytics, cookies or outside scripts.
  `public/_headers` allows this site and the API, and a new address needs it.
- The email goes to the API (`src/parts/joinList.ts`), which keeps the list; a link's
  `?from=` is all that is kept about where someone came from.
- What each page weighs is budgeted in `perf-budgets.json` (`site_scripts`,
  `site_pictures`). A new picture replaces one or is made smaller.

## Commands

- `pnpm dev:site` from the root: the page on port 3100, reloading as you edit.
- `pnpm verify`: types, Oxlint, Stylelint, the build, then the tests, which
  read the files it built.
- Look at the page at 1440, 1024, 768 and 390 pixels wide before you call a
  change to it finished. No test sees how it looks.
