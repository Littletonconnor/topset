// How a request becomes an answer, in either of MCP's two generations. From
// 2026-07-28 every request carries its own version and nothing is set up
// first; before it a client says hello with `initialize`. An AI moves to the
// new one when it is ready, so both are answered at the one address, by the
// same server, with one JSON body each: no tool streams, and the request's log
// line is written once the answer is whole.
import {
  createMcpHandler,
  isLegacyRequest,
  WebStandardStreamableHTTPServerTransport,
} from "@modelcontextprotocol/server";
import type { McpServer } from "@modelcontextprotocol/server";

export interface Answering {
  /** A new server for this request alone. */
  readonly build: () => McpServer;
  /** Told why a message was turned away before a server saw it; the server reports the rest itself. */
  readonly onRefusal: (error: Error) => void;
}

async function answerEarlier(request: Request, { build }: Answering): Promise<Response> {
  const server = build();
  // No sessionIdGenerator: stateless.
  const transport = new WebStandardStreamableHTTPServerTransport({ enableJsonResponse: true });
  await server.connect(transport);
  try {
    return await transport.handleRequest(request);
  } finally {
    await server.close();
  }
}

async function answerCurrent(request: Request, { build, onRefusal }: Answering): Promise<Response> {
  const handler = createMcpHandler(build, {
    legacy: "reject",
    responseMode: "json",
    // The lists change only with a deploy or a reconnect, so there is nothing to subscribe to.
    maxSubscriptions: 0,
    onerror: onRefusal,
    // The kit's own notes would go to the console; what matters reaches onRefusal.
    logger: {},
  });
  try {
    return await handler.fetch(request);
  } finally {
    await handler.close();
  }
}

export async function answer(request: Request, answering: Answering): Promise<Response> {
  return (await isLegacyRequest(request)) ? answerEarlier(request, answering) : answerCurrent(request, answering);
}
