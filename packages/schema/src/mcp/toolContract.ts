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
  /** Reads carry readOnlyHint; writes carry idempotentHint true and destructiveHint from `destructive`. */
  readonly readOnly: boolean;
  /**
   * A write that replaces, cancels, ends or undoes something already there,
   * such as a pending proposal or a saved report. Only purely additive writes
   * are false, as Claude's and ChatGPT's directories require: being undoable
   * alone doesn't make a write non-destructive.
   */
  readonly destructive: boolean;
  readonly description: string;
  readonly input: z.ZodType;
  readonly output: z.ZodType;
}

type ToolFields = Omit<ToolContract, "readOnly" | "audience" | "destructive">;

/**
 * MCP tool annotations, each hint set explicitly. Every tool works only on the
 * lifter's own Topset data (closed world). Reads change nothing; writes are
 * keyed by idempotency_key, so a retry with the same key writes nothing new.
 */
export function annotationsOf(tool: ToolContract) {
  return tool.readOnly
    ? { title: tool.title, readOnlyHint: true, destructiveHint: false, idempotentHint: true, openWorldHint: false }
    : {
        title: tool.title,
        readOnlyHint: false,
        destructiveHint: tool.destructive,
        idempotentHint: true,
        openWorldHint: false,
      };
}

export const read = (tool: ToolFields & { readonly scope: Scope }): ToolContract => ({
  ...tool,
  audience: "lifter",
  readOnly: true,
  destructive: false,
});

/** A write that only adds something new. */
export const write = (tool: ToolFields): ToolContract => ({
  ...tool,
  audience: "lifter",
  readOnly: false,
  destructive: false,
});

/** A write that replaces, cancels, ends or undoes something already there. */
export const replacingWrite = (tool: ToolFields): ToolContract => ({
  ...tool,
  audience: "lifter",
  readOnly: false,
  destructive: true,
});

/** A read for Topset's developer, across every lifter, such as their feedback. */
export const developerRead = (tool: ToolFields & { readonly scope: Scope }): ToolContract => ({
  ...tool,
  audience: "developer",
  readOnly: true,
  destructive: false,
});

/** A write for Topset's developer that sets who gets what. The same call twice changes nothing more. */
export const developerWrite = (tool: ToolFields & { readonly scope: Scope }): ToolContract => ({
  ...tool,
  audience: "developer",
  readOnly: false,
  destructive: true,
});
