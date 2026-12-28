// Which AI app is asking to connect, told by where it sends the lifter back.

type Client = "claude" | "chatgpt" | "gemini" | "cursor" | "other";

interface KnownApp {
  readonly origins: readonly string[];
  /** The start of the path, for an address the app shares with others. */
  readonly path?: string;
  readonly client: Client;
  readonly name: string;
}

/**
 * Known AI apps, recognised by where they ask Supabase to send the lifter
 * back. Anyone can register a client with any name, so the name alone never
 * earns a brand: a client called "Claude" whose redirect is elsewhere shows
 * its own name, marked as unconfirmed.
 */
const KNOWN: readonly KnownApp[] = [
  { origins: ["https://claude.ai", "https://claude.com"], client: "claude", name: "Claude" },
  { origins: ["https://chatgpt.com", "https://chat.openai.com"], client: "chatgpt", name: "ChatGPT" },
  { origins: ["https://gemini.google.com"], client: "gemini", name: "Gemini" },
  // Google's relay sends lifters back for every app that links a Google account, so a custom app
  // in Gemini is told apart by its path.
  {
    origins: ["https://oauth-redirect.googleusercontent.com"],
    path: "/r/user_bound_custom-mcp-",
    client: "gemini",
    name: "Gemini",
  },
  // Stored as cursor, xAI's one value: a new value would fail to decode in apps already installed.
  { origins: ["https://grok.com"], client: "cursor", name: "Grok" },
  // Cursor is now Grok Build: its web agents return to cursor.com, older desktop builds to a cursor:// link.
  {
    origins: ["https://www.cursor.com", "https://cursor.com", "cursor://anysphere.cursor-retrieval"],
    client: "cursor",
    name: "Grok Build",
  },
];

function returnsTo(app: KnownApp, url: URL): boolean {
  // Custom schemes have no web origin; compare scheme and host instead.
  const origin = url.origin === "null" ? `${url.protocol}//${url.host}` : url.origin;
  return app.origins.includes(origin) && url.pathname.startsWith(app.path ?? "");
}

export interface ClientIdentity {
  readonly client: Client;
  /** "Claude" for a recognised app; otherwise the name the app gave itself, trimmed to fit. */
  readonly name: string;
  /** Whether the redirect proved which app this is. */
  readonly verified: boolean;
}

export function clientOf(registeredName: string, redirectUri: string): ClientIdentity {
  const url = URL.parse(redirectUri);
  const known = url === null ? undefined : KNOWN.find((app) => returnsTo(app, url));
  if (known !== undefined) {
    return { client: known.client, name: known.name, verified: true };
  }
  const own = registeredName.trim().slice(0, 40);
  return { client: "other", name: own === "" ? "An AI app" : own, verified: false };
}
