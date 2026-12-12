// Talks MCP to the API the way an AI client does: JSON-RPC over HTTP POST to
// /v1. `rpcAs` skips HTTP and sign-in to call the handler as any caller, for
// tests about scopes.
import type { Caller, Deps } from "../src/services/caller.ts";
import { mcpHandler } from "../src/mcp/server.ts";

const HEADERS = { "content-type": "application/json", accept: "application/json, text/event-stream" };

export interface ToolResult {
  readonly isError?: boolean;
  readonly structuredContent?: Record<string, unknown>;
  readonly content: readonly { type: string; text: string }[];
}

let nextId = 1;

function body(method: string, params: unknown): string {
  nextId += 1;
  return JSON.stringify({ jsonrpc: "2.0", id: nextId, method, params });
}

async function resultOf(response: Response): Promise<Record<string, unknown>> {
  const json = (await response.json()) as { result?: Record<string, unknown>; error?: unknown };
  if (json.result === undefined) {
    throw new Error(`MCP error: ${JSON.stringify(json.error)}`);
  }
  return json.result;
}

/** Over real HTTP, signed in with a bearer token. */
export function mcpOverHttp(url: string, token: string) {
  const rpc = async (method: string, params: unknown = {}) =>
    resultOf(
      await fetch(`${url}/v1`, {
        method: "POST",
        headers: { ...HEADERS, authorization: `Bearer ${token}` },
        body: body(method, params),
      }),
    );
  return {
    rpc,
    listTools: async () => (await rpc("tools/list")).tools as { name: string; [key: string]: unknown }[],
    call: async (name: string, args: unknown = {}) =>
      (await rpc("tools/call", { name, arguments: args })) as unknown as ToolResult,
  };
}

/** The clock stands still in tests, so reads never refill; suites that make many get room for them. */
export const ROOMY_READS = 100_000;

/** Straight to the MCP handler as the given caller. */
export function mcpAs(
  deps: Deps,
  caller: Caller,
  options: { readonly readsPerMinute?: number; readonly developers?: readonly string[] } = {},
) {
  const handle = mcpHandler(deps, {
    readsPerMinute: options.readsPerMinute ?? ROOMY_READS,
    developers: options.developers ?? [],
  });
  const rpc = async (method: string, params: unknown = {}) =>
    resultOf(
      await handle(
        new Request("http://test/v1", { method: "POST", headers: HEADERS, body: body(method, params) }),
        caller,
      ),
    );
  return {
    rpc,
    listTools: async () => (await rpc("tools/list")).tools as { name: string }[],
    call: async (name: string, args: unknown = {}) =>
      (await rpc("tools/call", { name, arguments: args })) as unknown as ToolResult,
  };
}
