// pnpm new:entity <Name> <prefix>: a stored, per-athlete entity (RFC 0002,
// part 6). Its typed id and Zod schema in @topset/schema, registered in the
// contract; a valid and an invalid fixture; and its table in apps/api, keyed
// (athlete_id, id) with row-level security on. new.ts then regenerates
// openapi.json and writes the migration that adds the table.
import { fileStem, snake } from "./scaffold.ts";
import type { Plan } from "./scaffold.ts";

const SCHEMA = "packages/schema/";
const ZERO_ULID = "0".repeat(26);
const ACTOR = { kind: "user", connection_id: null, name: "You" };

function schemaFile(name: string): string {
  return `// ${name}: say what one ${name} records, and who writes it.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { ${name}ID } from "./ids.ts";

export const ${name} = z.object({
  id: ${name}ID,
  ...rowMeta,
});

export type ${name} = z.infer<typeof ${name}>;
`;
}

function tableFile(name: string, table: string): string {
  const variable = table.replaceAll(/_([a-z])/g, (_, letter: string) => letter.toUpperCase());
  return `// ${name}s, one row each, owned by an athlete (RFC 0010, part 3).
import { foreignKey, primaryKey, text } from "drizzle-orm/pg-core";
import type { ${name}ID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const ${variable} = topset
  .table(
    "${table}",
    {
      id: text("id").$type<${name}ID>().notNull(),
      ...rowColumns(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();
`;
}

function example(prefix: string) {
  const time = "2026-12-14T18:00:00.000Z";
  return {
    id: `${prefix}_${ZERO_ULID}`,
    athlete_id: `ath_${ZERO_ULID}`,
    created_at: time,
    created_by: ACTOR,
    updated_at: time,
    updated_by: ACTOR,
    rev: 0,
    deleted_at: null,
  };
}

const json = (value: unknown) => `${JSON.stringify(value, null, 2)}\n`;

export function planEntity(name: string, prefix: string, idsSource: string): Plan {
  if (!/^[A-Z][A-Za-z0-9]+$/.test(name)) {
    throw new Error(`"${name}" is not PascalCase. Name it like BodyMetric.`);
  }
  if (!/^[a-z]{2,4}$/.test(prefix)) {
    throw new Error(`"${prefix}" is not an id prefix: two to four lowercase letters.`);
  }
  if (idsSource.includes(`prefixedId("${prefix}"`)) {
    throw new Error(`The id prefix "${prefix}" is taken.`);
  }
  if (idsSource.includes(`export const ${name}ID`)) {
    throw new Error(`${name}ID already exists.`);
  }
  const file = fileStem(name);
  const table = `${snake(name)}s`;
  const valid = example(prefix);
  return {
    files: [
      { path: `${SCHEMA}src/${file}.ts`, content: schemaFile(name) },
      { path: `${SCHEMA}fixtures/valid/${name}/example.json`, content: json(valid) },
      {
        path: `${SCHEMA}fixtures/invalid/${name}/foreign-id.json`,
        content: json({ why: "The id carries another entity's prefix.", input: { ...valid, id: `ses_${ZERO_ULID}` } }),
      },
      { path: `apps/api/src/db/${file}s.ts`, content: tableFile(name, table) },
    ],
    edits: [
      {
        path: `${SCHEMA}src/ids.ts`,
        before: "export const CatalogExerciseID = z",
        text: `export const ${name}ID = prefixedId("${prefix}", "${name}ID");`,
      },
      { path: `${SCHEMA}src/ids.ts`, atEnd: true, text: `export type ${name}ID = z.infer<typeof ${name}ID>;` },
      {
        path: `${SCHEMA}src/contract.ts`,
        afterImports: true,
        text: `import * as ${file} from "./${file}.ts";`,
      },
      {
        path: `${SCHEMA}src/contract.ts`,
        before: "} satisfies Record<string, z.ZodType>;",
        text: `  ${name}: ${file}.${name},`,
      },
    ],
    migration: `add_${table}`,
    next: [
      `Add ${name}'s fields to ${SCHEMA}src/${file}.ts and to its table, then its fixtures.`,
      "Run pnpm gen after each change: it rewrites openapi.json and the migration.",
      "apps/api tests count the tables in the topset schema; update their counts.",
      "Read and write it only through a service, and extend apps/api/test/isolation.test.ts.",
    ],
  };
}
