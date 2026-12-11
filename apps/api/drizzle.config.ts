// Drizzle Kit reads the tables in src/db/ and writes the next SQL migration
// into db/migrations/ (RFC 0010, part 1). Run it with `pnpm gen`.
import { defineConfig } from "drizzle-kit";

export default defineConfig({
  dialect: "postgresql",
  schema: "./src/db/*.ts",
  out: "./db/migrations",
  schemaFilter: ["topset"],
});
