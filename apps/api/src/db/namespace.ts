// Every Topset table lives in the `topset` Postgres schema, which Supabase's
// data API does not expose (RFC 0010, part 3).
import { pgSchema } from "drizzle-orm/pg-core";

export const topset = pgSchema("topset");
