// One JSON object per line (RFC 0012, part 5): to stdout, and in development to
// a file as well, so an agent can read .logs/api.log after a run. With a
// forward, each line also goes to crash reporting (src/crashReporting.ts).
//
// How to write a line (RFC 0015, part 4; topset/log-shape enforces it): the
// message is a fixed lowercase phrase naming the event, never built from
// values; fields have snake_case keys and carry counts, durations, statuses,
// route patterns and code-defined names. Nothing that identifies the lifter or
// their training: no ids, emails, tokens, names, loads, reps or RPE. A fact
// about a request joins its one `request` line (src/requestEvent.ts).
import { appendFileSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";
import { requestRef } from "./requestEvent.ts";
import { scrubText } from "./scrub.ts";

export type Level = "debug" | "info" | "warn" | "error";
export type Fields = Readonly<Record<string, unknown>>;

/** Where a line goes besides stdout: crash reporting, when it runs. */
export type Forward = (level: Level, msg: string, fields: Fields) => void;

export interface Logger {
  readonly log: (level: Level, msg: string, fields?: Fields) => void;
}

export interface LogSinks {
  readonly write: (line: string) => void;
  readonly file?: string | undefined;
  readonly now?: () => Date;
  readonly forward?: Forward | undefined;
}

/** An error as written: its text without the lifter's data, and the database's code when one caused it. */
function described(error: Error): Fields {
  const { cause } = error;
  return {
    name: error.name,
    message: scrubText(error.message),
    stack: error.stack === undefined ? undefined : scrubText(error.stack),
    ...(cause instanceof Error ? { cause: described(cause) } : {}),
    ...("code" in error && typeof error.code === "string" ? { code: error.code } : {}),
  };
}

function errorFields(fields: Fields): Fields {
  const { err } = fields;
  return err instanceof Error ? { ...fields, err: described(err) } : fields;
}

/** Every line written while a request is answered names that request, so its lines can be read together. */
function withRequest(fields: Fields): Fields {
  const ref = requestRef();
  return ref === undefined ? fields : { ...fields, request_ref: ref };
}

export function createLogger(sinks: LogSinks): Logger {
  const now = sinks.now ?? (() => new Date());
  if (sinks.file !== undefined) {
    mkdirSync(dirname(sinks.file), { recursive: true });
  }
  return {
    log(level, msg, given = {}) {
      const fields = withRequest(given);
      const line = `${JSON.stringify({ time: now().toISOString(), level, msg, ...errorFields(fields) })}\n`;
      sinks.write(line);
      if (sinks.file !== undefined) {
        appendFileSync(sinks.file, line);
      }
      sinks.forward?.(level, msg, fields);
    },
  };
}

/** A logger that drops everything, for tests that do not read logs. */
export const silentLogger: Logger = { log: () => undefined };
