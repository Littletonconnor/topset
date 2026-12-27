// Whether a database connection is encrypted. Production's database is another
// company's, reached over a network neither of us owns, and postgres.js sends
// everything in the clear unless told otherwise. So every connection to another
// machine is encrypted, and one the server won't encrypt fails. Only a database
// on this machine (Docker, in local work and CI) is left as its address says.
import type postgres from "postgres";

const THIS_MACHINE = new Set(["localhost", "127.0.0.1", "[::1]"]);

/** The setting that also checks the server's certificate: stricter than ours, so an address that asks for it keeps it. */
const STRICTER = "verify-full";

/** The postgres.js options that encrypt a connection to `url`; spread them into its options. */
export function encryption(url: string): Pick<postgres.Options<Record<string, never>>, "ssl"> {
  const { hostname, searchParams } = new URL(url);
  const asked = searchParams.get("sslmode") ?? searchParams.get("ssl");
  return THIS_MACHINE.has(hostname) || asked === STRICTER ? {} : { ssl: "require" };
}
