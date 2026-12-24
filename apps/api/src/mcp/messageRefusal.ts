// Why the MCP transport turned a message away, as a name for the request's
// event. The transport only says it in a sentence, and that sentence can
// quote what the client sent, so it is matched here and never logged.

const REASONS = [
  ["Bad Request: Unsupported protocol version", "unsupported_version"],
  ["Not Acceptable", "not_acceptable"],
  ["Unsupported Media Type", "not_json"],
  ["Method not allowed", "wrong_method"],
  ["Parse error", "unreadable"],
  ["Invalid Request", "invalid_request"],
] as const;

export type MessageRefusal = (typeof REASONS)[number][1] | "other";

/** "unsupported_version" for a client newer than this server, "unreadable" for a body that isn't JSON-RPC. */
export function messageRefusal(error: Error): MessageRefusal {
  return REASONS.find(([start]) => error.message.startsWith(start))?.[1] ?? "other";
}
