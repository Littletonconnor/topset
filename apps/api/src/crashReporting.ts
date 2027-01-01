// Sends the API's failures and logs to Sentry (RFC 0015, part 7). The one file
// that imports the SDK: everything else logs through src/log.ts, whose lines
// reach Sentry through the forward this returns. Without a DSN nothing starts.
import * as Sentry from "@sentry/node";
import type { Breadcrumb, ErrorEvent, ExhaustiveDataCollection } from "@sentry/node";
import type { Fields, Forward, Level } from "./log.ts";
import { RequestIssue, requestAccount } from "./requestEvent.ts";
import { scrubText } from "./scrub.ts";

export interface CrashReportingOptions {
  readonly dsn: string | undefined;
  readonly environment: string;
  /** The commit being served; Sentry names the release after it. */
  readonly release: string | undefined;
}

export interface CrashReporting {
  /** Hands one log line to Sentry: as a log, and as an issue when a warn or error line carries an error. */
  readonly forward: Forward;
  /** Sends what is queued, then stops. Waits at most `ms`. */
  readonly close: (ms: number) => Promise<void>;
}

/** Nothing the SDK finds by itself about the lifter, the request or the machine's memory leaves the process. */
const NOTHING_COLLECTED = {
  userInfo: false,
  cookies: false,
  httpHeaders: { request: false, response: false },
  httpBodies: [],
  urlQueryParams: false,
  graphQL: { document: false, variables: false },
  genAI: { inputs: false, outputs: false },
  mcp: { inputs: false, outputs: false },
  databaseQueryData: false,
  queues: false,
  stackFrameVariables: false,
  // The repository is public, so the lines around each frame reveal nothing.
  frameContextLines: 5,
} satisfies ExhaustiveDataCollection;

/**
 * The event as sent: no request and no transaction (both hold the request's
 * path, which carries link codes and record ids; the tags name the route as
 * registered), nothing of the user but their account id, and nothing an
 * exception's message quotes, its causes' included.
 */
export function scrubEvent(event: ErrorEvent): ErrorEvent {
  const values = event.exception?.values?.map((exception) =>
    exception.value === undefined ? exception : { ...exception, value: scrubText(exception.value) },
  );
  const { request: _request, transaction: _transaction, user, ...others } = event;
  const rest = user?.id === undefined ? others : { ...others, user: { id: user.id } };
  return values === undefined ? rest : { ...rest, exception: { ...event.exception, values } };
}

/** Outgoing calls name the lifter's account in their address, and console lines can hold anything: neither is a step worth keeping. */
export function keepBreadcrumb(crumb: Breadcrumb): Breadcrumb | null {
  return crumb.category === "http" || crumb.category === "fetch" || crumb.category === "console" ? null : crumb;
}

type Attribute = string | number | boolean;

/** The fields a log line may send: scalars only, and an error as its name. */
export function attributesOf(fields: Fields): Record<string, Attribute> {
  const entries = Object.entries(fields).flatMap(([key, value]): [string, Attribute][] => {
    if (value instanceof Error) {
      return [[`${key}_name`, value.name]];
    }
    // Random, made for one request: the one UUID that is about nobody.
    if (key === "request_ref" && typeof value === "string") {
      return [[key, value]];
    }
    if (typeof value === "string") {
      return [[key, scrubText(value)]];
    }
    return typeof value === "number" || typeof value === "boolean" ? [[key, value]] : [];
  });
  return Object.fromEntries(entries);
}

const SEND: Readonly<Record<Level, (message: string, attributes: Record<string, Attribute>) => void>> = {
  debug: Sentry.logger.debug,
  info: Sentry.logger.info,
  warn: Sentry.logger.warn,
  error: Sentry.logger.error,
};

/** Issues one kind of failure may send an hour. Every one is still a log line; past this the quota matters more. */
const ISSUES_PER_HOUR = 20;
const HOUR_MS = 3_600_000;

/** Lets each kind of issue through a fixed number of times an hour, so an outage can't spend the month's quota. */
export function issueThrottle(now: () => number, perHour = ISSUES_PER_HOUR): (kind: string) => boolean {
  const sent = new Map<string, { since: number; count: number }>();
  return (kind) => {
    const at = now();
    const last = sent.get(kind);
    const window = last === undefined || at - last.since >= HOUR_MS ? { since: at, count: 0 } : last;
    sent.set(kind, { since: window.since, count: window.count + 1 });
    return window.count < perHour;
  };
}

const mayReport = issueThrottle(() => performance.now());

/** The database's own code for what went wrong (23505, a unique clash), from whichever error in the chain has one. */
export function causeCode(error: Error): string | null {
  if ("code" in error && typeof error.code === "string") {
    return error.code;
  }
  return error.cause instanceof Error ? causeCode(error.cause) : null;
}

interface ReportedLine {
  readonly level: "error" | "warn";
  readonly msg: string;
  readonly err: Error;
  readonly attributes: Readonly<Record<string, Attribute>>;
}

/** Sends the line's error as an issue: "error" lines alert, "warn" lines wait to be burned down. */
function report(line: ReportedLine): void {
  const { level, msg, err, attributes } = line;
  const grouping = err instanceof RequestIssue ? err.grouping : [err.name, String(attributes.route ?? attributes.tool)];
  if (!mayReport([msg, ...grouping].join(" "))) {
    return;
  }
  Sentry.withScope((scope) => {
    const code = causeCode(err);
    const account = requestAccount();
    if (account !== null) {
      scope.setUser({ id: account });
    }
    scope.setLevel(level === "warn" ? "warning" : "error");
    scope.setTags({ ...attributes, msg, ...(code === null ? {} : { cause_code: code }) });
    if (err instanceof RequestIssue) {
      scope.setFingerprint([msg, ...err.grouping]);
    }
    Sentry.captureException(err);
  });
}

function forward(level: Level, msg: string, fields: Fields): void {
  const attributes = attributesOf(fields);
  const account = requestAccount();
  SEND[level](msg, account === null ? attributes : { ...attributes, "user.id": account });
  if ((level === "error" || level === "warn") && fields.err instanceof Error) {
    report({ level, msg, err: fields.err, attributes });
  }
}

/** Starts the SDK, or returns null when there is no DSN (local work, tests, CI). */
export function startCrashReporting(options: CrashReportingOptions): CrashReporting | null {
  if (options.dsn === undefined) {
    return null;
  }
  Sentry.init({
    dsn: options.dsn,
    environment: options.environment,
    release: options.release,
    dataCollection: NOTHING_COLLECTED,
    // Request timing is in the request logs; no spans, so no traced URLs.
    tracesSampleRate: 0,
    beforeSend: scrubEvent,
    beforeBreadcrumb: keepBreadcrumb,
  });
  return {
    forward,
    close: async (ms) => {
      await Sentry.close(ms);
    },
  };
}
