// The MCP server, stateless: each request builds a server for its caller,
// answers through the web-standard Streamable HTTP transport, and closes.
// tools/list serves the contract's own definitions from @topset/schema, in
// contract order, limited to the tools this caller's scopes allow; tools/call
// runs each tool's handler in handlers.ts. Prompts, resources and the server
// instructions carry Topset's voice to every client.
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { WebStandardStreamableHTTPServerTransport } from "@modelcontextprotocol/sdk/server/webStandardStreamableHttp.js";
import {
  CallToolRequestSchema,
  ListToolsRequestSchema,
  ListToolsResultSchema,
} from "@modelcontextprotocol/sdk/types.js";
import type { CallToolResult } from "@modelcontextprotocol/sdk/types.js";
import { toolDefinitions } from "@topset/schema/mcp/jsonSchema.ts";
import { silentLogger } from "../log.ts";
import type { Logger } from "../log.ts";
import { addToEvent } from "../requestEvent.ts";
import type { Caller, Deps } from "../services/caller.ts";
import { withOwnExercises } from "../services/catalog.ts";
import { devConnection } from "../services/connections.ts";
import { listCustomExercises } from "../services/customExercises.ts";
import { inUnits, lifterUnits } from "../services/lifterUnits.ts";
import { READS_PER_MINUTE } from "../services/readLimit.ts";
import { audienceIncludes, mayUse } from "./calls.ts";
import type { BoundTool, CallContext } from "./calls.ts";
import { TOOL_HANDLERS } from "./handlers.ts";
import { SERVER_INSTRUCTIONS } from "./instructions.ts";
import { messageRefusal } from "./messageRefusal.ts";
import { registerPrompts } from "./prompts.ts";
import { registerResources } from "./resources.ts";

export const SERVER_INFO = { name: "topset", title: "Topset", version: "0.1.0" } as const;

function handlerOf(name: string): BoundTool | undefined {
  return Object.hasOwn(TOOL_HANDLERS, name) ? TOOL_HANDLERS[name] : undefined;
}

/** Built once: the definitions of the tools this server has handlers for, checked against MCP's Tool shape. */
const DEFINITIONS = ListToolsResultSchema.parse({
  tools: toolDefinitions()
    .filter((definition) => handlerOf(definition.name) !== undefined)
    // scope is Topset's own field, not part of MCP's Tool.
    .map(({ name, title, description, annotations, inputSchema, outputSchema }) => ({
      name,
      title,
      description,
      annotations,
      inputSchema,
      outputSchema,
    })),
}).tools;

function listFor(caller: Caller) {
  return DEFINITIONS.filter((definition) => {
    const bound = handlerOf(definition.name);
    return bound !== undefined && mayUse(caller, bound.contract);
  });
}

function unknownTool(name: string): CallToolResult {
  const message = `No tool named ${name}. Call tools/list for the tools this connection can use.`;
  return { content: [{ type: "text", text: message }], isError: true };
}

/**
 * Builds the server for one caller. McpServer runs the protocol; the tools
 * requests are answered here rather than by its registerTool, so tools/list
 * serves the committed definitions and a hidden tool answers scope_missing.
 */
function buildServer(context: CallContext): McpServer {
  const capabilities = { tools: { listChanged: false }, resources: {}, prompts: {}, completions: {} };
  const mcp = new McpServer(SERVER_INFO, { capabilities, instructions: SERVER_INSTRUCTIONS });
  registerResources(mcp, context);
  registerPrompts(mcp, context.caller);
  const { server } = mcp;
  server.onerror = (error) => {
    const reason = messageRefusal(error);
    addToEvent({ message_refusal: reason });
    // A known reason is the client's, and the request's own line now says it. Anything else is ours to look at.
    if (reason === "other") {
      context.logger.log("warn", "mcp message failed", { kind: error.name });
    }
  };
  server.setRequestHandler(ListToolsRequestSchema, () => ({ tools: listFor(context.caller) }));
  server.setRequestHandler(CallToolRequestSchema, async (request) => {
    const bound = handlerOf(request.params.name);
    // To anyone but the developer, a developer tool does not exist.
    if (bound === undefined || !audienceIncludes(context.caller, bound.contract)) {
      addToEvent({ tool_outcome: "refused", refusal: "unknown_tool" });
      return unknownTool(request.params.name);
    }
    return bound.call(context, request.params.arguments);
  });
  return mcp;
}

export interface McpOptions {
  /** Dev sign-in reaches MCP as the lifter; run that as the "Dev" connection. Never in production. */
  readonly devSignIn?: boolean;
  /** Reads a connection may make a minute. Tests that time hundreds of reads raise it. */
  readonly readsPerMinute?: number;
  /** Where a tool that throws is logged. Tests that do not read logs leave it out. */
  readonly logger?: Logger;
  /** Topset's developers (DEVELOPER_ATHLETE_IDS): only their connections see developer tools. */
  readonly developers?: readonly string[];
}

/** Marks the caller as a developer when the server names their athlete. */
function withDeveloper(caller: Caller, options: McpOptions): Caller {
  return options.developers?.includes(caller.athleteId) === true ? { ...caller, developer: true } : caller;
}

/** MCP is for AI connections: the lifter's own sign-in can't call tools, except in dev. */
async function connectionCaller(deps: Deps, caller: Caller, options: McpOptions): Promise<Caller | null> {
  if (caller.connection !== null) {
    return withDeveloper(caller, options);
  }
  const dev = options.devSignIn === true ? await devConnection(deps, caller) : null;
  return dev === null ? null : withDeveloper(dev, options);
}

export function mcpHandler(deps: Deps, options: McpOptions = {}) {
  return async (request: Request, signedIn: Caller): Promise<Response> => {
    const caller = await connectionCaller(deps, signedIn, options);
    if (caller === null) {
      return Response.json(
        { error: "forbidden", message: "Connect an AI to Topset to use its tools." },
        { status: 403 },
      );
    }
    const [unit, ownExercises] = await Promise.all([lifterUnits(deps, caller), listCustomExercises(deps, caller)]);
    const server = buildServer({
      deps,
      caller,
      readsPerMinute: options.readsPerMinute ?? READS_PER_MINUTE,
      logger: options.logger ?? silentLogger,
    });
    // No sessionIdGenerator: stateless. JSON replies: no tool streams.
    const transport = new WebStandardStreamableHTTPServerTransport({ enableJsonResponse: true });
    await server.connect(transport);
    try {
      // Every display string in the reply reads the lifter's unit, and every tool knows the lifter's own exercises.
      return await inUnits(unit, () => withOwnExercises(ownExercises, () => transport.handleRequest(request)));
    } finally {
      await server.close();
    }
  };
}
