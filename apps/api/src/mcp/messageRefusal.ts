// Why a message was turned away before any tool saw it, as a name for the
// request's event. MCP's kit only says it in a sentence, and that sentence can
// quote what the client sent, so it is matched here and never logged.

const REASONS = [
  ["Unsupported protocol version", "unsupported_version"],
  ["Bad Request: Unsupported protocol version", "unsupported_version"],
  // From 2026-07-28 the version, method and tool are named in the headers and the message, and must agree.
  ["Rejected inbound request (modern-header-without-claim)", "version_unexplained"],
  ["Rejected inbound request (envelope-invalid)", "invalid_request"],
  ["Rejected inbound request", "headers_disagree"],
  ["subscriptions/listen refused", "nothing_to_follow"],
  ["Not Acceptable", "not_acceptable"],
  ["Unsupported Media Type", "not_json"],
  ["Method not allowed", "wrong_method"],
  ["Parse error", "unreadable"],
  ["Invalid Request", "invalid_request"],
] as const;

export type MessageRefusal = (typeof REASONS)[number][1] | "other";

/** "unsupported_version" for a client newer than this server, "unreadable" for a body that isn't JSON-RPC. */
export function messageRefusal(error: Error): MessageRefusal {
  if (error instanceof SyntaxError) {
    return "unreadable";
  }
  return REASONS.find(([start]) => error.message.startsWith(start))?.[1] ?? "other";
}
