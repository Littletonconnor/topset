// pnpm probe: checks the live service from outside, the way an AI app and the
// phone reach it. A scheduled workflow runs it, so a broken deploy, a lapsed
// domain or a data API that starts answering rows is caught within hours.
//
// Last, it calls faster than one address may, naming a new made-up address each
// time, and expects to be slowed down all the same.
//
// Without PROBE_EMAIL and PROBE_PASSWORD it checks only what needs no account.
// With them it signs in as the test athlete and reads their programs.
// Exits 1 when a check fails; prints one line per check either way.
import { lookup } from "node:dns";
import { request } from "node:https";
import { TABLES } from "./probeTables.ts";

const PUBLIC_URL = process.env.PROBE_URL ?? "https://mcp.gettopset.app";
// The project's public address and publishable key, the same the iPhone app ships with.
const SUPABASE_URL = "https://wizgcgxtvqrfspurqakd.supabase.co";
const PUBLISHABLE_KEY = "sb_publishable_EKtjiIgKnZiAfYMeAdnH0w_ChyWSdm_";
const TIMEOUT_MS = 15_000;
/** Any name under up.railway.app answers with Railway's edge, which knows Topset by the Host header. */
const RAILWAY_EDGE = "topset.up.railway.app";
/** More than the 60 a minute one address may make without signing in (src/http/requestLimits.ts). */
const FLOOD = 75;

interface Outcome {
  readonly name: string;
  readonly problem: string | null;
}

/** One field of a JSON reply, or undefined. */
async function fieldOf(response: Response, key: string): Promise<unknown> {
  const body: unknown = await response.json().catch(() => null);
  return typeof body === "object" && body !== null
    ? Object.entries(body).find(([name]) => name === key)?.[1]
    : undefined;
}

/** One request, tried again when no answer came at all: a dropped connection is not a broken service. */
async function get(url: string, init: RequestInit = {}): Promise<Response> {
  const ask = async () => fetch(url, { ...init, signal: AbortSignal.timeout(TIMEOUT_MS) });
  return ask().catch(ask);
}

async function check(name: string, run: () => Promise<string | null>): Promise<Outcome> {
  try {
    return { name, problem: await run() };
  } catch (error) {
    return { name, problem: error instanceof Error ? error.message : "unknown error" };
  }
}

async function health(): Promise<string | null> {
  const response = await get(`${PUBLIC_URL}/healthz`);
  const body = await response.text();
  return response.status === 200 && body.includes('"ok":true') ? null : `answered ${response.status}: ${body}`;
}

async function resourceMetadata(): Promise<string | null> {
  const response = await get(`${PUBLIC_URL}/.well-known/oauth-protected-resource/v1`);
  const resource = await fieldOf(response, "resource");
  return response.status === 200 && resource === `${PUBLIC_URL}/v1` ? null : `answered ${response.status}`;
}

async function mcpNeedsSignIn(): Promise<string | null> {
  const response = await get(`${PUBLIC_URL}/v1`, {
    method: "POST",
    headers: { "content-type": "application/json", accept: "application/json, text/event-stream" },
    body: JSON.stringify({ jsonrpc: "2.0", id: 1, method: "tools/list" }),
  });
  const challenge = response.headers.get("www-authenticate") ?? "";
  return response.status === 401 && challenge.includes("resource_metadata")
    ? null
    : `answered ${response.status} with challenge "${challenge}"`;
}

/** Every table read through Supabase's data API, as `token`'s role: none may answer a row. */
async function dataApiIsEmpty(token: string): Promise<string | null> {
  const leaks = await Promise.all(
    TABLES.map(async (table) => {
      const response = await get(`${SUPABASE_URL}/rest/v1/${table}?select=*&limit=1`, {
        headers: { apikey: PUBLISHABLE_KEY, authorization: `Bearer ${token}`, "accept-profile": "topset" },
      });
      if (response.status >= 500) {
        return `${table} answered ${response.status}`;
      }
      const body: unknown = response.ok ? await response.json() : [];
      return Array.isArray(body) && body.length > 0 ? `${table} returned rows` : null;
    }),
  );
  const found = leaks.filter((leak) => leak !== null);
  return found.length === 0 ? null : found.join("; ");
}

async function signIn(email: string, password: string): Promise<string> {
  const response = await get(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
    method: "POST",
    headers: { apikey: PUBLISHABLE_KEY, "content-type": "application/json" },
    body: JSON.stringify({ email, password }),
  });
  const token = await fieldOf(response, "access_token");
  if (typeof token !== "string") {
    throw new TypeError(`sign-in answered ${response.status}`);
  }
  return token;
}

async function readsPrograms(token: string): Promise<string | null> {
  const response = await get(`${PUBLIC_URL}/v1/programs`, { headers: { authorization: `Bearer ${token}` } });
  const programs = await fieldOf(response, "programs");
  return response.status === 200 && Array.isArray(programs) ? null : `answered ${response.status}`;
}

/** The status of one page read that claims to come from `address`, through `host`'s own servers. */
async function statusClaiming(address: string, host: string): Promise<number> {
  const { hostname } = new URL(PUBLIC_URL);
  return new Promise((resolve, reject) => {
    const call = request(
      {
        hostname,
        servername: hostname,
        path: "/privacy",
        // Railway's edge may answer with a certificate in its own name, and nothing private is sent.
        rejectUnauthorized: host === hostname,
        lookup: (_name, options, done) => {
          lookup(host, options, done);
        },
        headers: {
          "x-real-ip": address,
          "x-forwarded-for": address,
          // Cloudflare refuses a caller who sends its own header, before Topset sees the call.
          ...(host === hostname ? {} : { "cf-connecting-ip": address }),
        },
        timeout: TIMEOUT_MS,
      },
      (response) => {
        response.resume();
        resolve(response.statusCode ?? 0);
      },
    );
    call.on("timeout", () => {
      call.destroy(new Error("no answer in time"));
    });
    call.on("error", reject);
    call.end();
  });
}

/** Made-up addresses must not each get a limit of their own: some of the calls are told to wait. */
async function slowsMadeUpAddresses(host: string): Promise<string | null> {
  const statuses = await Promise.all(
    Array.from({ length: FLOOD }, async (_, i) => statusClaiming(`198.51.100.${i + 1}`, host)),
  );
  const slowed = statuses.filter((status) => status === 429).length;
  const other = statuses.filter((status) => status !== 429 && status !== 200);
  if (other.length > 0) {
    return `answered ${[...new Set(other)].join(", ")}`;
  }
  console.log(`probe:       ${slowed} of ${FLOOD} calls told to wait`);
  return slowed > 0 ? null : `answered all ${FLOOD} calls`;
}

const outcomes = await Promise.all([
  check("health check", health),
  check("OAuth resource metadata", resourceMetadata),
  check("MCP refuses a call without a token", mcpNeedsSignIn),
  check("data API returns no rows to the public key", async () => dataApiIsEmpty(PUBLISHABLE_KEY)),
]);

const { PROBE_EMAIL: email, PROBE_PASSWORD: password } = process.env;
if (email === undefined || email === "" || password === undefined || password === "") {
  console.log("probe: skipped the signed-in checks; PROBE_EMAIL and PROBE_PASSWORD are not set.");
} else {
  const token = await signIn(email, password).catch((error: unknown) => error);
  if (typeof token === "string") {
    outcomes.push(
      await check("test athlete reads their programs", async () => readsPrograms(token)),
      await check("data API returns no rows to a signed-in lifter", async () => dataApiIsEmpty(token)),
    );
  } else {
    outcomes.push({ name: "test athlete signs in", problem: token instanceof Error ? token.message : "failed" });
  }
}

// Last, because they use up this address's requests for the minute.
outcomes.push(
  await check("the limit holds through Cloudflare", async () => slowsMadeUpAddresses(new URL(PUBLIC_URL).hostname)),
  await check("the limit holds at Railway's edge", async () => slowsMadeUpAddresses(RAILWAY_EDGE)),
);

for (const { name, problem } of outcomes) {
  console.log(problem === null ? `probe: ok    ${name}` : `probe: FAIL  ${name}: ${problem}`);
}
if (outcomes.some((outcome) => outcome.problem !== null)) {
  process.exitCode = 1;
}
