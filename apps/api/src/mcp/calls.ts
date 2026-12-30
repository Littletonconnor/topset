// One path for every tool call: scope check, strict input parsing, the read
// limit, the handler, and a result in both forms. Results carry structuredContent that
// matches the tool's outputSchema, and the same JSON as text for clients that
// read only content. Failures come back as isError results the model can act on,
// as text only: clients check any structuredContent against the outputSchema.
import type { CallToolResult } from "@modelcontextprotocol/server";
import { TOOLS } from "@topset/schema/mcp/tools.ts";
import type { ToolContract } from "@topset/schema/mcp/toolContract.ts";
import type { z } from "zod";
import type { Logger } from "../log.ts";
import { addInvalid, addToEvent } from "../requestEvent.ts";
import { hasScope } from "../services/caller.ts";
import type { Caller, Deps } from "../services/caller.ts";
import { failure, isFailure } from "../services/failures.ts";
import type { Failure } from "../services/failures.ts";
import { readLimited } from "../services/readLimit.ts";
import { isUnreachable } from "../services/unreachable.ts";
import { storableText } from "../storableText.ts";

export interface BoundTool {
  readonly contract: ToolContract;
  readonly call: (context: CallContext, args: unknown) => Promise<CallToolResult>;
}

export interface CallContext {
  readonly deps: Deps;
  readonly caller: Caller;
  /** The connection's read limit; reads past it answer rate_limited. */
  readonly readsPerMinute: number;
  /** A tool that throws is logged here, so it reaches crash reporting before MCP turns it into an error reply. */
  readonly logger: Logger;
}

function asResult(value: Record<string, unknown>): CallToolResult {
  return { content: [{ type: "text", text: JSON.stringify(value) }], structuredContent: value };
}

/** A failure as the model reads it: the error JSON as text, flagged isError. */
function asError(failed: Failure): CallToolResult {
  addToEvent({ tool_outcome: "refused", refusal: failed.error.code });
  return { content: [{ type: "text", text: JSON.stringify(failed) }], isError: true };
}

function invalidInput(error: z.ZodError): Failure {
  addInvalid(error);
  const issues = error.issues.map((issue) => ({ path: issue.path.join("."), message: issue.message }));
  const first = issues[0];
  const where = first === undefined || first.path === "" ? "input" : first.path;
  return failure(
    "invalid_input",
    {
      message: first === undefined ? "The input did not match the schema." : `${where}: ${first.message}`,
      fix: "Correct the fields in details.issues and call again. The tool's inputSchema lists every field.",
    },
    { issues },
  );
}

function missingScope(tool: ToolContract): Failure {
  return failure("scope_missing", {
    message: `${tool.name} needs the ${tool.scope} permission, which this connection does not have.`,
    fix: "Ask the lifter to grant it in the Topset app under Settings › Connections.",
  });
}

/** Whether the caller is shown a tool at all: developer tools exist only for Topset's developer. */
export const audienceIncludes = (caller: Caller, tool: ToolContract): boolean =>
  tool.audience === "lifter" || caller.developer === true;

/** Whether the caller may see and call a tool. */
export function mayUse(caller: Caller, tool: ToolContract): boolean {
  return audienceIncludes(caller, tool) && (tool.scope === "original" || hasScope(caller, tool.scope));
}

function contractFor(name: string): ToolContract {
  const contract = TOOLS.find((tool) => tool.name === name);
  if (contract === undefined) {
    throw new Error(`No tool named ${name} in @topset/schema`);
  }
  return contract;
}

/** What the model reads when the database is down: the lifter's training is safe, and the same call works later. */
const READ_LATER = "Topset can't be reached right now. The lifter's training is safe. Try again in a few minutes.";
const WRITE_LATER = `${READ_LATER} Send the same call with the same idempotency_key, so nothing is saved twice.`;

/** Runs a handler; a throw is a server bug, logged with the tool's name and thrown on. */
async function runLogged<T>(context: CallContext, contract: ToolContract, run: () => Promise<T>): Promise<T> {
  try {
    return await run();
  } catch (error) {
    addToEvent({ tool_outcome: "failed" });
    if (isUnreachable(error)) {
      context.logger.log("warn", "tool could not reach a service", { tool: contract.name, err: error });
      throw new Error(contract.readOnly ? READ_LATER : WRITE_LATER, { cause: error });
    }
    context.logger.log("error", "tool failed", { tool: contract.name, err: error });
    throw error;
  }
}

/**
 * Binds a handler to its contract. The schemas are passed again so the handler
 * is typed by them, and must be the contract's own objects.
 */
export function bind<I extends z.ZodType, O extends z.ZodObject>(
  schemas: { name: string; input: I; output: O },
  run: (context: CallContext, input: z.output<I>) => Promise<z.input<O> | Failure>,
): BoundTool {
  const contract = contractFor(schemas.name);
  if (contract.input !== schemas.input || contract.output !== schemas.output) {
    throw new Error(`${schemas.name} must be bound with the schemas its contract names`);
  }
  return {
    contract,
    call: async (context, args) => {
      addToEvent({ tool: contract.name });
      if (!mayUse(context.caller, contract)) {
        return asError(missingScope(contract));
      }
      const parsed = schemas.input.safeParse(storableText(args ?? {}));
      if (!parsed.success) {
        return asError(invalidInput(parsed.error));
      }
      const limited = contract.readOnly
        ? await runLogged(context, contract, async () =>
            readLimited(context.deps, context.caller, { perMinute: context.readsPerMinute }),
          )
        : null;
      if (limited !== null) {
        return asError(limited);
      }
      const output = await runLogged(context, contract, () => run(context, parsed.data));
      if (isFailure(output)) {
        return asError(output);
      }
      // A result that breaks the contract is a server bug: fail loudly rather than mislead the model.
      const result = await runLogged(context, contract, async () => schemas.output.parseAsync(output));
      addToEvent({ tool_outcome: "ok" });
      return asResult(result);
    },
  };
}
