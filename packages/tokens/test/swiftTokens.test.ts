import { readFileSync } from "node:fs";
import { expect, test } from "vitest";
import { SWIFT_HEADER, swiftTokens } from "../src/swiftTokens.ts";
import { parseTokens } from "../src/tokens.ts";

const tokens = parseTokens(JSON.parse(readFileSync(new URL("../tokens.json", import.meta.url), "utf8")));

test("every colour carries its dark and light value with alpha", () => {
  const swift = swiftTokens(tokens);
  expect(swift).toContain("    public static let bg = dynamic(dark: (0x000000, 1), light: (0xF2F2F7, 1))");
  expect(swift).toContain(
    "    public static let ink2 = dynamic(\n        dark: (0xEBEBF5, 0.55), light: (0x3C3C43, 0.73),",
  );
});

test("a colour with a high-contrast pair carries it for Increase Contrast", () => {
  expect(swiftTokens(tokens)).toContain("        highContrast: (dark: (0xEBEBF5, 0.8), light: (0x3C3C43, 0.95)))");
});

test("a high-contrast value that is not #RRGGBB is refused, naming the token", () => {
  const bg = { description: "Background.", dark: "#000000", light: "#FFFFFF" };
  const color = { bg: { ...bg, highContrast: { dark: "#000000", light: "white" } } };
  expect(() => parseTokens({ ...tokenFile(), color })).toThrow("color.bg.highContrast.light must be");
});

test("sizes are CGFloat constants with their descriptions as doc comments", () => {
  const swift = swiftTokens(tokens);
  expect(swift).toContain(
    "    /// The live workout's one primary action: Log set, Finish.\n    public static let primary: CGFloat = 64",
  );
  expect(swift).toContain("public enum Space {\n    public static let s1: CGFloat = 4");
});

test("number styles become an enum with a size and a weight per case", () => {
  const swift = swiftTokens(tokens);
  expect(swift).toContain("        case .hero: 56");
  expect(swift).toContain("        case .md: .bold");
});

test("motion tokens become cases with their springs", () => {
  const swift = swiftTokens(tokens);
  expect(swift).toContain("public enum Motion: CaseIterable, Sendable {");
  expect(swift).toContain("        case .tap: .snappy(duration: 0.2)");
  expect(swift).toContain("        case .layout: .smooth(duration: 0.35)");
});

test("a motion slower than half a second is refused", () => {
  const motion = { open: { description: "Opens.", curve: "smooth", duration: 0.8 } };
  expect(() => parseTokens({ ...tokenFile(), motion })).toThrow(
    "tokens.json: motion.open.duration must be at most 0.5",
  );
});

test("an unknown curve is refused", () => {
  const motion = { open: { description: "Opens.", curve: "bouncy", duration: 0.3 } };
  expect(() => parseTokens({ ...tokenFile(), motion })).toThrow("tokens.json: motion.open.curve must be one of");
});

test("the file says it is generated, first", () => {
  expect(swiftTokens(tokens).startsWith(SWIFT_HEADER)).toBe(true);
});

test("long descriptions wrap before 100 columns", () => {
  const lines = swiftTokens(tokens).split("\n");
  expect(lines.filter((line) => line.length > 100)).toEqual([]);
});

test("a colour that is not #RRGGBB is refused, naming the token", () => {
  const broken = { ...tokenFile(), color: { bg: { description: "Background.", dark: "black", light: "#FFFFFF" } } };
  expect(() => parseTokens(broken)).toThrow("tokens.json: color.bg.dark must be");
});

test("an unknown weight is refused", () => {
  const broken = { ...tokenFile(), number: { hero: { description: "Hero.", size: 56, weight: "fat" } } };
  expect(() => parseTokens(broken)).toThrow("tokens.json: number.hero.weight must be one of");
});

test("an alpha outside 0 to 1 is refused", () => {
  const color = { bg: { description: "Background.", dark: "#000000", light: "#FFFFFF", darkAlpha: 1.5 } };
  expect(() => parseTokens({ ...tokenFile(), color })).toThrow("color.bg.darkAlpha must be");
});

function tokenFile(): Record<string, unknown> {
  const value: unknown = JSON.parse(readFileSync(new URL("../tokens.json", import.meta.url), "utf8"));
  return typeof value === "object" && value !== null ? { ...value } : {};
}
