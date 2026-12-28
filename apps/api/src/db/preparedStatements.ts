// Named prepared statements for every query Drizzle sends. Drizzle's
// postgres.js driver asks for an unnamed statement each time, and postgres.js
// answers that by asking Postgres to describe the parameters first and
// waiting, so every query with a parameter took two trips to the database.
// With a named statement a connection describes a query once, and each run
// after that is one trip. The session pooler keeps named statements, and
// connections live until the next deploy, so each query is prepared once.
// A migration that changes a column's type makes the kept statement fail once,
// and postgres.js prepares it again and retries before anyone sees the error.
// The same place times every query, for the request's one log line.
import type postgres from "postgres";
import { countQuery } from "../requestEvent.ts";

type Callback = (...args: readonly unknown[]) => unknown;

const isFunction = (value: unknown): value is Callback => typeof value === "function";
const isObject = (value: unknown): value is object => typeof value === "object" && value !== null;

/**
 * A query that counts its time on the request that awaits it. postgres.js
 * sends a query when it is first awaited, so the clock starts there.
 */
function timed(query: unknown): unknown {
  if (!isObject(query) || !("then" in query) || !isFunction(query.then)) {
    return query;
  }
  const { then } = query;
  const settle = (started: number, callback: unknown): unknown =>
    isFunction(callback)
      ? (value: unknown) => {
          countQuery(performance.now() - started);
          return callback(value);
        }
      : callback;
  Object.defineProperty(query, "then", {
    configurable: true,
    value: (onDone: unknown, onFailed: unknown) => {
      const started = performance.now();
      return Reflect.apply(then, query, [settle(started, onDone), settle(started, onFailed)]);
    },
  });
  return query;
}

/** An `unsafe` that names its statement whatever options Drizzle passes. */
const prepared =
  (owner: object, unsafe: Callback): Callback =>
  (query, parameters, options) =>
    timed(Reflect.apply(unsafe, owner, [query, parameters, { ...(isObject(options) ? options : {}), prepare: true }]));

/** `begin` or `savepoint`, so the client it hands its callback prepares too. */
const scoped =
  (owner: object, open: Callback): Callback =>
  (...args) =>
    Reflect.apply(
      open,
      owner,
      args.map((arg) => (isFunction(arg) ? (client: postgres.TransactionSql) => arg(preparing(client)) : arg)),
    );

/** The same client, with every query Drizzle sends through it kept as a named statement. */
export function preparing<T extends postgres.ISql>(client: T): T {
  return new Proxy(client, {
    get(target, property) {
      const value: unknown = Reflect.get(target, property);
      if (!isFunction(value)) {
        return value;
      }
      if (property === "unsafe") {
        return prepared(target, value);
      }
      return property === "begin" || property === "savepoint" ? scoped(target, value) : value;
    },
  });
}
