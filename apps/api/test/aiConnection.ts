// An AI connection made the way the OAuth flow will make one, for tests that
// write through MCP tools. Each call is a new connection, so rate limits and
// the one-pending-per-subject rule never leak between tests.
import { randomBytes } from "node:crypto";
import type { Scope } from "@topset/schema/audit.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { ToolError } from "@topset/schema/mcp/envelope.ts";
import { expect } from "vitest";
import type { z } from "zod";
import { aiConnections } from "../src/db/connections.ts";
import { ALL_SCOPES, userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { connectionCaller } from "../src/services/connections.ts";
import { newId } from "../src/services/ids.ts";
import { ConnectionID } from "@topset/schema/ids.ts";
import type { ToolResult } from "./mcpClient.ts";

export interface ConnectOptions {
  readonly name?: string;
  readonly scopes?: readonly Scope[];
  readonly autoAccept?: "off" | "session_adjustments";
  readonly saveReports?: boolean;
  readonly sharesHealth?: boolean;
}

export async function connectAi(deps: Deps, athleteId: AthleteID, options: ConnectOptions = {}): Promise<Caller> {
  const lifter = userCaller(athleteId);
  const id = newId("con", ConnectionID);
  const scopes = options.scopes ?? ALL_SCOPES;
  await deps.db.insert(aiConnections).values({
    id,
    athleteId,
    createdBy: lifter.actor,
    updatedBy: lifter.actor,
    client: "claude",
    displayName: options.name ?? "Claude",
    oauthClientId: `client_${randomBytes(6).toString("hex")}`,
    scopes: [...scopes],
    autoAccept: options.autoAccept ?? "off",
    saveReports: options.saveReports ?? true,
    sharesHealth: options.sharesHealth ?? true,
    // As the consent page sets it: the Home box ticked or not.
    postsToHome: scopes.includes("home:write"),
  });
  const caller = await connectionCaller(deps, lifter, id);
  if (caller === null) {
    throw new Error("The connection was just made");
  }
  return caller;
}

/** The structured result of a call that succeeded, checked against the tool's output schema. */
export function okOf<S extends z.ZodType>(result: ToolResult, schema: S): z.output<S> {
  if (result.isError === true) {
    throw new TypeError(`Tool failed: ${result.content[0]?.text ?? ""}`);
  }
  return schema.parse(result.structuredContent);
}

/** The error a failed call returns, checked to carry the code and a fix. */
export function errorOf(result: ToolResult, code: string) {
  expect(result.isError).toBe(true);
  expect(result.structuredContent).toBeUndefined();
  const { error } = ToolError.parse(JSON.parse(result.content[0]?.text ?? "null"));
  expect(error.code).toBe(code);
  expect(error.fix.length).toBeGreaterThan(0);
  return error;
}

/** The reason and a fresh idempotency key every write takes. */
export const write = (reason = "Bench stalled two weeks running") => ({
  reason,
  idempotency_key: randomBytes(8).toString("hex"),
});
