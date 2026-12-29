// Sends an email address to Topset's API, which keeps the list. The page holds
// no list of its own.
const LIST = "https://mcp.gettopset.app/early-access";

export type JoinResult = "joined" | "invalid" | "busy" | "failed";

const RESULTS: Readonly<Record<number, JoinResult>> = { 204: "joined", 400: "invalid", 429: "busy" };

/** `search` is the page's own query, such as "?from=tiktok": the one thing kept about where a visitor came from. */
export async function joinList(email: string, search: string, send: typeof fetch = fetch): Promise<JoinResult> {
  const from = new URLSearchParams(search).get("from");
  try {
    const answer = await send(LIST, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(from === null ? { email } : { email, from }),
    });
    return RESULTS[answer.status] ?? "failed";
  } catch {
    return "failed";
  }
}
