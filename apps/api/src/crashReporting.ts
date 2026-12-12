// Sends the API's failures and logs to Sentry (RFC 0015, part 7). The one file
// that imports the SDK: everything else logs through src/log.ts, whose lines
// reach Sentry through the forward this returns. Without a DSN nothing starts.
import * as Sentry from "@sentry/node";
import type { ErrorEvent, ExhaustiveDataCollection } from "@sentry/node";
import type { Fields, Forward, Level } from "./log.ts";

export interface CrashReportingOptions {
  readonly dsn: string | undefined;
  readonly environment: string;
  /** The commit being served; Sentry names the release after it. */
  readonly release: string | undefined;
}

export interface CrashReporting {
  /** Hands one log line to Sentry: as a log, and as an issue when it carries an error. */
  readonly forward: Forward;
  /** Sends what is queued, then stops. Waits at most `ms`. */
  readonly close: (ms: number) => Promise<void>;
}

/** Nothing about the lifter, the request or the machine's memory leaves the process. */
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

/** Drizzle's query errors end with the query's bound values: loads, reps, ids. */
const QUERY_PARAMS = /\s*params:[\s\S]*$/u;

/** An exception's message without the values a failed query carried. */
export function scrubMessage(message: string): string {
  return message.replace(QUERY_PARAMS, " params: [dropped]");
}

/**
 * The event as sent: no request (its path carries record ids), no user, and
 * no query values in any exception's message, its causes' included.
 */
export function scrubEvent(event: ErrorEvent): ErrorEvent {
  const values = event.exception?.values?.map((exception) =>
    exception.value === undefined ? exception : { ...exception, value: scrubMessage(exception.value) },
  );
  const { request: _request, user: _user, ...rest } = event;
  return values === undefined ? rest : { ...rest, exception: { ...event.exception, values } };
}

type Attribute = string | number | boolean;

/** The fields a log line may send: scalars only, and an error as its name. */
export function attributesOf(fields: Fields): Record<string, Attribute> {
  const entries = Object.entries(fields).flatMap(([key, value]): [string, Attribute][] => {
    if (value instanceof Error) {
      return [[`${key}_name`, value.name]];
    }
    return typeof value === "string" || typeof value === "number" || typeof value === "boolean" ? [[key, value]] : [];
  });
  return Object.fromEntries(entries);
}

const SEND: Readonly<Record<Level, (message: string, attributes: Record<string, Attribute>) => void>> = {
  debug: Sentry.logger.debug,
  info: Sentry.logger.info,
  warn: Sentry.logger.warn,
  error: Sentry.logger.error,
};

function forward(level: Level, msg: string, fields: Fields): void {
  const attributes = attributesOf(fields);
  SEND[level](msg, attributes);
  if (level === "error" && fields.err instanceof Error) {
    const { err } = fields;
    Sentry.withScope((scope) => {
      scope.setTags({ ...attributes, msg });
      Sentry.captureException(err);
    });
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
  });
  return {
    forward,
    close: async (ms) => {
      await Sentry.close(ms);
    },
  };
}
