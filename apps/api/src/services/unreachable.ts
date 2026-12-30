// Topset runs on two outside services: Supabase's database and its sign-in.
// When one can't be reached, a request fails for a reason that has nothing to
// do with it, and the phone and an AI must hear "try again", never "you are
// signed out" or "that is gone".

/** Sign-in's own calls to Supabase, when they got no usable answer. */
export class SupabaseUnreachable extends Error {
  constructor(what: string, options?: ErrorOptions) {
    super(`Supabase could not be reached for ${what}`, options);
    this.name = "SupabaseUnreachable";
  }
}

/** What postgres.js, Node's sockets and Postgres itself say when there is nothing at the other end. */
const NO_CONNECTION = new Set([
  "CONNECT_TIMEOUT",
  "CONNECTION_CLOSED",
  "CONNECTION_ENDED",
  "CONNECTION_DESTROYED",
  "ECONNREFUSED",
  "ECONNRESET",
  "EHOSTUNREACH",
  "ENETUNREACH",
  "ENOTFOUND",
  "EAI_AGAIN",
  "EPIPE",
  "ETIMEDOUT",
  // Too many connections, then the database stopping, crashing and starting.
  "53300",
  "57P01",
  "57P02",
  "57P03",
]);

/** Postgres's own class of connection failures: 08000, 08006 and the rest. */
const CONNECTION_CLASS = /^08[0-9A-Z]{3}$/u;

/** Whether a request failed because the database or sign-in can't be reached, from whichever error in the chain says so. */
export function isUnreachable(error: unknown): boolean {
  if (!(error instanceof Error)) {
    return false;
  }
  const code = "code" in error && typeof error.code === "string" ? error.code : "";
  return (
    error instanceof SupabaseUnreachable ||
    NO_CONNECTION.has(code) ||
    CONNECTION_CLASS.test(code) ||
    isUnreachable(error.cause)
  );
}
