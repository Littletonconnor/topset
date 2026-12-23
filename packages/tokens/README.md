# @topset/tokens

Topset's design tokens: the colors, spacing, sizes and motion the iPhone app is drawn with.

Each value is written once, in [`tokens.json`](tokens.json). `pnpm gen` turns the file into Swift, and the app's screens read only the generated names. Changing the accent color is a one-line edit.

## What's in it

| Group       | Swift type    | What it sets                                                         |
| ----------- | ------------- | -------------------------------------------------------------------- |
| `color`     | `Palette`     | Backgrounds, text, the accent, chart and status colors, plate colors |
| `space`     | `Space`       | Gaps and padding                                                     |
| `radius`    | `Radius`      | Corner radii                                                         |
| `hitTarget` | `HitTarget`   | Minimum tap sizes, including larger ones for use mid-workout         |
| `number`    | `NumberStyle` | Sizes and weights for figures                                        |
| `motion`    | `Motion`      | The springs every animation uses                                     |

Every color has a dark and a light value. Colors for text and edges also have a pair for the Increase Contrast setting. Each token carries a description, which becomes its documentation comment in Xcode.

## Changing a token

1. Edit `tokens.json`:

   ```json
   "bg": {
     "description": "Screen background.",
     "dark": "#000000",
     "light": "#F2F2F7"
   }
   ```

2. Run `pnpm gen` from the repository root. It writes:

   ```swift
   /// Screen background.
   public static let bg = dynamic(dark: (0x000000, 1), light: (0xF2F2F7, 1))
   ```

3. Commit both files. `pnpm verify` fails when the generated file, `Tokens.swift` in the app's `DesignSystem` target, is out of date.

## Files

- `tokens.json`: the tokens.
- `src/tokens.ts`: reads and validates the file.
- `src/swiftTokens.ts`: writes the Swift.
- `scripts/gen.ts`: the command behind `pnpm gen` and its check.

The rules for naming and choosing values are in [`AGENTS.md`](AGENTS.md).
