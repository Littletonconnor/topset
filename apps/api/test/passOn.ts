// Hands a request to the real API and its answer back, for the live server that
// stands between the phone and the API. The answer's headers go back too: the
// app believes only an answer that carries Topset's own.
import type { IncomingMessage } from "node:http";

/** About one connection or how the bytes were packed, so not for the next one. fetch has already unpacked the body. */
const OF_THE_CONNECTION = new Set(["host", "connection", "keep-alive", "transfer-encoding", "content-length"]);
const OF_THE_ANSWER = new Set([...OF_THE_CONNECTION, "content-encoding"]);

export interface Answer {
  readonly status: number;
  readonly headers: Record<string, string>;
  readonly body: Buffer;
}

export async function passOn(
  request: Pick<IncomingMessage, "method" | "url" | "headers">,
  body: Buffer,
  apiUrl: string,
): Promise<Answer> {
  const headers = Object.fromEntries(
    Object.entries(request.headers).filter(([name]) => !OF_THE_CONNECTION.has(name)),
  ) as Record<string, string>;
  const method = request.method ?? "GET";
  const reply = await fetch(`${apiUrl}${request.url ?? "/"}`, {
    method,
    headers,
    ...(method === "GET" || method === "HEAD" ? {} : { body: new Uint8Array(body) }),
  });
  return {
    status: reply.status,
    headers: Object.fromEntries([...reply.headers].filter(([name]) => !OF_THE_ANSWER.has(name))),
    body: Buffer.from(await reply.arrayBuffer()),
  };
}
