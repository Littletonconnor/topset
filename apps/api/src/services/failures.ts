// A failure a tool reports back to the model, shaped as the contract's
// ToolError: what went wrong and what to do next, so the model can fix its call.
import type { ErrorCode, ToolError } from "@topset/schema/mcp/envelope.ts";
import type { z } from "zod";

export type Failure = ToolError;

export function failure(
  code: z.infer<typeof ErrorCode>,
  text: { message: string; fix: string },
  details: Record<string, unknown> | null = null,
): Failure {
  return { error: { code, message: text.message, fix: text.fix, details } };
}

export function isFailure(value: unknown): value is Failure {
  return typeof value === "object" && value !== null && "error" in value && Object.keys(value).length === 1;
}
