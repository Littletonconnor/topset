// The shape of tokens.json, and a parser that refuses anything else, so a typo
// in a token fails `pnpm gen` instead of reaching the app.

/** A colour's two values, with their alphas. */
export interface ColorPair {
  /** "#RRGGBB" in dark mode, the primary theme. */
  readonly dark: string;
  readonly light: string;
  readonly darkAlpha: number;
  readonly lightAlpha: number;
}

export interface ColorToken extends ColorPair {
  readonly description: string;
  /** The pair drawn while Increase Contrast is on; null keeps the usual one. */
  readonly highContrast: ColorPair | null;
}

export interface SizeToken {
  readonly description: string | null;
  readonly value: number;
}

export type Weight = "regular" | "medium" | "semibold" | "bold" | "heavy" | "black";

export interface NumberToken {
  readonly description: string;
  readonly size: number;
  readonly weight: Weight;
}

export type Curve = "smooth" | "snappy";

export interface MotionToken {
  readonly description: string;
  /** SwiftUI's spring preset: smooth has no bounce, snappy a little. */
  readonly curve: Curve;
  /** Perceptual seconds, above 0 and at most `MAX_DURATION`. */
  readonly duration: number;
}

/** Interface motion past half a second starts to feel like a wait. */
export const MAX_DURATION = 0.5;

export interface Group<T> {
  readonly description: string | null;
  readonly tokens: readonly (readonly [string, T])[];
}

export interface Tokens {
  readonly color: Group<ColorToken>;
  readonly space: Group<SizeToken>;
  readonly radius: Group<SizeToken>;
  readonly hitTarget: Group<SizeToken>;
  readonly number: Group<NumberToken>;
  readonly motion: Group<MotionToken>;
}

const HEX = /^#[0-9A-F]{6}$/;
const NAME = /^[a-z][A-Za-z0-9]*$/;
const WEIGHTS: readonly Weight[] = ["regular", "medium", "semibold", "bold", "heavy", "black"];
const CURVES: readonly Curve[] = ["smooth", "snappy"];

type Json = Readonly<Record<string, unknown>>;

function isObject(value: unknown): value is Json {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function fail(path: string, wanted: string): never {
  throw new Error(`tokens.json: ${path} must be ${wanted}.`);
}

function text(value: unknown, path: string): string {
  return typeof value === "string" && value.length > 0 ? value : fail(path, "a non-empty string");
}

function positive(value: unknown, path: string): number {
  return typeof value === "number" && value > 0 ? value : fail(path, "a positive number");
}

function hex(value: unknown, path: string): string {
  return typeof value === "string" && HEX.test(value) ? value : fail(path, 'an upper-case "#RRGGBB" colour');
}

function alpha(value: unknown, path: string): number {
  if (value === undefined) {
    return 1;
  }
  return typeof value === "number" && value > 0 && value <= 1 ? value : fail(path, "a number above 0, at most 1");
}

function group<T>(value: unknown, path: string, token: (raw: unknown, at: string) => T): Group<T> {
  if (!isObject(value)) {
    return fail(path, "an object");
  }
  const description = value.$description === undefined ? null : text(value.$description, `${path}.$description`);
  const tokens = Object.entries(value)
    .filter(([name]) => !name.startsWith("$"))
    .map(([name, raw]) => {
      if (!NAME.test(name)) {
        fail(`${path}.${name}`, "named in lowerCamelCase");
      }
      return [name, token(raw, `${path}.${name}`)] as const;
    });
  return { description, tokens };
}

function colorPair(raw: unknown, path: string): ColorPair {
  if (!isObject(raw)) {
    return fail(path, "an object");
  }
  return {
    dark: hex(raw.dark, `${path}.dark`),
    light: hex(raw.light, `${path}.light`),
    darkAlpha: alpha(raw.darkAlpha, `${path}.darkAlpha`),
    lightAlpha: alpha(raw.lightAlpha, `${path}.lightAlpha`),
  };
}

function color(raw: unknown, path: string): ColorToken {
  if (!isObject(raw)) {
    return fail(path, "an object");
  }
  return {
    description: text(raw.description, `${path}.description`),
    ...colorPair(raw, path),
    highContrast: raw.highContrast === undefined ? null : colorPair(raw.highContrast, `${path}.highContrast`),
  };
}

function size(raw: unknown, path: string): SizeToken {
  if (!isObject(raw)) {
    return fail(path, "an object");
  }
  const description = raw.description === undefined ? null : text(raw.description, `${path}.description`);
  return { description, value: positive(raw.value, `${path}.value`) };
}

function numberStyle(raw: unknown, path: string): NumberToken {
  if (!isObject(raw)) {
    return fail(path, "an object");
  }
  const weight =
    WEIGHTS.find((known) => known === raw.weight) ?? fail(`${path}.weight`, `one of ${WEIGHTS.join(", ")}`);
  return {
    description: text(raw.description, `${path}.description`),
    size: positive(raw.size, `${path}.size`),
    weight,
  };
}

function motion(raw: unknown, path: string): MotionToken {
  if (!isObject(raw)) {
    return fail(path, "an object");
  }
  const curve = CURVES.find((known) => known === raw.curve) ?? fail(`${path}.curve`, `one of ${CURVES.join(", ")}`);
  const duration = positive(raw.duration, `${path}.duration`);
  if (duration > MAX_DURATION) {
    fail(`${path}.duration`, `at most ${MAX_DURATION} seconds`);
  }
  return { description: text(raw.description, `${path}.description`), curve, duration };
}

export function parseTokens(value: unknown): Tokens {
  if (!isObject(value)) {
    return fail("the file", "an object");
  }
  return {
    color: group(value.color, "color", color),
    space: group(value.space, "space", size),
    radius: group(value.radius, "radius", size),
    hitTarget: group(value.hitTarget, "hitTarget", size),
    number: group(value.number, "number", numberStyle),
    motion: group(value.motion, "motion", motion),
  };
}
