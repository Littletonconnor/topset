// The five resources: the glossary, the training methodology, the program's JSON Schema, the exercises
// (the lifter's own and the catalog) and the lifter's profile. Each is also reachable through a tool, for
// clients that never read resources. The profile counts as a read.
import { ProtocolError, ProtocolErrorCode } from "@modelcontextprotocol/server";
import type { McpServer, ReadResourceResult } from "@modelcontextprotocol/server";
import { programJsonSchema } from "@topset/schema/mcp/jsonSchema.ts";
import {
  ATHLETE_URI,
  EXERCISES_URI,
  GLOSSARY_URI,
  METHODOLOGY_URI,
  PROGRAM_SCHEMA_URI,
  RESOURCES,
} from "@topset/schema/mcp/resources.ts";
import type { ResourceContract } from "@topset/schema/mcp/resources.ts";
import { addToEvent } from "../requestEvent.ts";
import { hasScope } from "../services/caller.ts";
import { searchCatalog } from "../services/catalog.ts";
import type { Searchable } from "../services/catalog.ts";
import { listCustomExercises } from "../services/customExercises.ts";
import { athleteProfile } from "../services/profile.ts";
import { readLimited } from "../services/readLimit.ts";
import type { CallContext } from "./calls.ts";
import { GLOSSARY } from "./glossary.ts";
import { METHODOLOGY } from "./methodology.ts";

/** Reads a resource; a throw that isn't a refusal is a server bug, logged before MCP turns it into an error reply. */
async function readLogged(context: CallContext, resource: ResourceContract, read: Read): Promise<string> {
  addToEvent({ resource: resource.name });
  try {
    return await read(context);
  } catch (error) {
    if (!(error instanceof ProtocolError)) {
      context.logger.log("error", "resource failed", { resource: resource.name, err: error });
    }
    throw error;
  }
}

type Read = (context: CallContext) => Promise<string> | string;

/** Built once: neither changes while the server runs. */
let programSchema: string | null = null;
let catalogEntries: readonly ReturnType<typeof entryOf>[] | null = null;

function entryOf(row: Searchable & Pick<ReturnType<typeof searchCatalog>[number], "tracking"> & { id: string }) {
  return {
    id: row.id,
    name: row.name,
    pattern: row.movement_pattern,
    primary: row.primary_muscles,
    secondary: row.secondary_muscles,
    equipment: row.equipment,
    tracking: row.tracking,
  };
}

async function exerciseList({ deps, caller }: CallContext): Promise<string> {
  catalogEntries ??= searchCatalog({}).map(entryOf);
  const own = await listCustomExercises(deps, caller);
  return JSON.stringify({ exercises: [...own.map(entryOf), ...catalogEntries] });
}

async function athlete({ deps, caller, readsPerMinute }: CallContext): Promise<string> {
  const limited = await readLimited(deps, caller, { perMinute: readsPerMinute });
  if (limited !== null) {
    throw new ProtocolError(
      ProtocolErrorCode.InvalidRequest,
      `${limited.error.message} ${limited.error.fix}`,
      limited.error.details,
    );
  }
  return JSON.stringify(await athleteProfile(deps, caller));
}

const READERS: Readonly<Record<string, Read>> = {
  [GLOSSARY_URI]: () => GLOSSARY,
  [METHODOLOGY_URI]: () => METHODOLOGY,
  [PROGRAM_SCHEMA_URI]: () => {
    programSchema ??= JSON.stringify(programJsonSchema());
    return programSchema;
  },
  [EXERCISES_URI]: exerciseList,
  [ATHLETE_URI]: athlete,
};

/** An AI may keep the reference texts for an hour; the profile and the lifter's own exercises are read anew. */
const cacheHintOf = ({ uri }: ResourceContract) => ({
  ttlMs: uri === ATHLETE_URI || uri === EXERCISES_URI ? 0 : 60 * 60_000,
  cacheScope: "private" as const,
});

function register(server: McpServer, context: CallContext, resource: ResourceContract): void {
  const read = READERS[resource.uri];
  if (read === undefined) {
    throw new Error(`No reader for ${resource.uri}`);
  }
  const { uri, title, description, mimeType } = resource;
  const annotations = { audience: ["assistant" as const], priority: uri === GLOSSARY_URI ? 0.8 : 0.5 };
  server.registerResource(
    resource.name,
    uri,
    { title, description, mimeType, annotations, cacheHint: cacheHintOf(resource) },
    async (): Promise<ReadResourceResult> => ({
      contents: [{ uri, mimeType, text: await readLogged(context, resource, read) }],
    }),
  );
}

export function registerResources(server: McpServer, context: CallContext): void {
  for (const resource of RESOURCES) {
    if (resource.scope === null || hasScope(context.caller, resource.scope)) {
      register(server, context, resource);
    }
  }
}
