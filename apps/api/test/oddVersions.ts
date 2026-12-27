// The versions of a request body the odd-input sweep sends: the same body with one field changed to something no form
// sends but an import, a paste or an older app does.

export interface OddVersion {
  /** "exercises.0.note as an invisible character", for the failure. */
  readonly what: string;
  /** JSON text, because some of these don't survive being parsed and written again. */
  readonly body: string;
}

const MARK = "@@odd@@";
const STRINGS: Readonly<Record<string, string>> = {
  "an invisible character": String.raw`"Seat 4\u0000 pin 6"`,
  "half an emoji": String.raw`"Seat \ud83d"`,
  "far too long": JSON.stringify("a".repeat(5000)),
  "nothing": '""',
  "a date that isn't one": '"2026-02-31"',
};
const NUMBERS: Readonly<Record<string, string>> = {
  "less than nothing": "-1",
  "a fraction": "0.3333333333",
  "past what the database holds": "99999999999",
  "past every number": "1e999",
};
const ANY: Readonly<Record<string, string>> = { "null": "null", "a list": "[]" };

type Path = readonly (string | number)[];

/** Every field, with only the first item of each list, since the rest have the same shape. */
function fields(value: unknown, path: Path = []): { path: Path; value: unknown }[] {
  if (Array.isArray(value)) {
    return [{ path, value }, ...(value.length === 0 ? [] : fields(value[0], [...path, 0]))];
  }
  if (typeof value === "object" && value !== null) {
    const inside = Object.entries(value).flatMap(([key, child]) => fields(child, [...path, key]));
    return path.length === 0 ? inside : [{ path, value }, ...inside];
  }
  return [{ path, value }];
}

function replaced(value: unknown, [key, ...rest]: Path): unknown {
  if (key === undefined) {
    return MARK;
  }
  if (Array.isArray(value)) {
    return value.map((item: unknown, index) => (index === key ? replaced(item, rest) : item));
  }
  return Object.fromEntries(
    Object.entries(value ?? {}).map(([name, child]) => [name, name === key ? replaced(child, rest) : child]),
  );
}

export function oddVersions(body: unknown): OddVersion[] {
  return fields(body).flatMap(({ path, value }) => {
    const text = JSON.stringify(replaced(body, path));
    const values = {
      ...ANY,
      ...(typeof value === "string" ? STRINGS : {}),
      ...(typeof value === "number" ? NUMBERS : {}),
    };
    return Object.entries(values).map(([name, json]) => ({
      what: `${path.join(".")} as ${name}`,
      body: text.replace(JSON.stringify(MARK), () => json),
    }));
  });
}
