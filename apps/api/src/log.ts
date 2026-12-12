// One JSON object per line (RFC 0012, part 5): to stdout, and in development to
// a file as well, so an agent can read .logs/api.log after a run. With a
// forward, each line also goes to crash reporting (src/crashReporting.ts).
//
// How to write a line (RFC 0015, part 4; topset/log-shape enforces it): the
// message is a fixed lowercase phrase naming the event, never built from
// values; fields have snake_case keys and carry counts, durations, statuses,
// route patterns and code-defined names. Nothing that identifies the lifter or
// their training: no ids, emails, tokens, names, loads, reps or RPE.
import { appendFileSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";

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

function errorFields(fields: Fields): Fields {
  const { err } = fields;
  if (!(err instanceof Error)) {
    return fields;
  }
  return { ...fields, err: { name: err.name, message: err.message, stack: err.stack } };
}

export function createLogger(sinks: LogSinks): Logger {
  const now = sinks.now ?? (() => new Date());
  if (sinks.file !== undefined) {
    mkdirSync(dirname(sinks.file), { recursive: true });
  }
  return {
    log(level, msg, fields = {}) {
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
