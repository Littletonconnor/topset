# packages/tokens

Topset's design tokens: colours (dark and light), spacing, corner radii, tap
targets, number styles and motion (the springs every animation uses). `tokens.json` is the one place a colour or size is
written; the app reads them from the generated `Tokens.swift` and
the website from `tokens.css`.

## Rules

- Edit `tokens.json`, then run `pnpm gen` from the repo root. Never edit
  `apps/ios/Packages/TopsetKit/Sources/DesignSystem/Generated/Tokens.swift`
  or `apps/marketing/src/app/tokens.css`; `pnpm verify` fails when one is stale.
- Colours are upper-case `#RRGGBB` with an optional `darkAlpha` and
  `lightAlpha`. Dark is the primary theme. A `highContrast` pair is drawn
  while the lifter has Increase Contrast on; text and edges need one.
- Every colour has a description, which becomes its doc comment in Swift.
- Motion tokens are SwiftUI springs, `smooth` or `snappy`, at most 0.5 s.
  The rules for using them are in `rfc/0008-instant.md`, part 7.
- Text styles that follow Dynamic Type live in Swift, in
  `apps/ios/Packages/TopsetKit/Sources/DesignSystem/Font+Topset.swift`.

## Commands

- `pnpm verify`: typecheck, lint, the generated-file check and tests.
