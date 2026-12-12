// What one MCP tool promises: its name, who may call it, and the input and
// output schemas. tools.ts lists every tool with the helpers below.
import type { z } from "zod";
import type { Scope } from "../audit.ts";

export interface ToolContract {
  readonly name: string;
  /** Shown to people in the client's tool list. */
  readonly title: string;
  /** health:read also gates readiness fields inside other reads; revert_change takes the original write's scope. */
  readonly scope: Scope | "original";
  /**
   * lifter: any connection with the scope. developer: only connections of the
   * athletes the server names as Topset's developers; every other caller is
   * never shown the tool.
   */
  readonly audience: "lifter" | "developer";
  /** Reads carry readOnlyHint; writes carry destructiveHint false and idempotentHint true. */
  readonly readOnly: boolean;
  readonly description: string;
  readonly input: z.ZodType;
  readonly output: z.ZodType;
}

type ToolFields = Omit<ToolContract, "readOnly" | "audience">;

/**
 * MCP tool annotations. Every tool works only on Topset's own data (closed
 * world). Reads change nothing; writes are reviewed proposals or undoable
 * entries keyed by idempotency_key, so none is destructive and a retry with
 * the same key writes nothing new.
 */
export function annotationsOf(tool: ToolContract) {
  return tool.readOnly
    ? { title: tool.title, readOnlyHint: true, idempotentHint: true, openWorldHint: false }
    : { title: tool.title, readOnlyHint: false, destructiveHint: false, idempotentHint: true, openWorldHint: false };
}

export const read = (tool: ToolFields & { readonly scope: Scope }): ToolContract => ({
  ...tool,
  audience: "lifter",
  readOnly: true,
});

export const write = (tool: ToolFields): ToolContract => ({ ...tool, audience: "lifter", readOnly: false });

/** A read for Topset's developer, across every lifter, such as their feedback. */
export const developerRead = (tool: ToolFields & { readonly scope: Scope }): ToolContract => ({
  ...tool,
  audience: "developer",
  readOnly: true,
});
