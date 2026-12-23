// The one event a request leaves behind. While a request runs, whatever is
// learned about it (who is calling, which tool, why it was refused, how long
// the database took) is added here, and the HTTP app sends it all as the
// single `request` line when the reply is ready. One search then answers what
// happened, instead of several thin lines that have to be joined by hand.
//
// The keys follow src/log.ts's rules, and topset/log-shape checks them.
import { AsyncLocalStorage } from "node:async_hooks";

export type EventValue = string | number | boolean;
export type EventFields = Readonly<Record<string, EventValue>>;

interface RequestEvent {
  /** Made fresh for each request, by the phone or here. It joins the phone's failure to this line and means nothing after. */
  readonly ref: string;
  readonly fields: Record<string, EventValue>;
  /** The lifter's account id, once the token is checked. Crash reporting alone reads it. */
  account: string | null;
  queries: number;
  queryMs: number;
  slowestQueryMs: number;
}

const current = new AsyncLocalStorage<RequestEvent>();

/** Runs `work` as the request `ref`: everything added inside lands on its event. */
export function inRequest<T>(ref: string, work: () => T): T {
  return current.run({ ref, fields: {}, account: null, queries: 0, queryMs: 0, slowestQueryMs: 0 }, work);
}

/** The reference of the request being answered, or undefined outside one. */
export const requestRef = (): string | undefined => current.getStore()?.ref;

/** Remembers whose request this is, for crash reporting. It joins no log line of Topset's own. */
export function setAccount(id: string): void {
  const event = current.getStore();
  if (event !== undefined) {
    event.account = id;
  }
}

/** Whose request is being answered, or null when nobody has signed in or none is. */
export const requestAccount = (): string | null => current.getStore()?.account ?? null;

/** Adds what was learned to the request's event. Outside a request it does nothing. */
export function addToEvent(fields: EventFields): void {
  const event = current.getStore();
  if (event !== undefined) {
    Object.assign(event.fields, fields);
  }
}

/** Counts one finished query and its time. Queries that ran side by side each count in full. */
export function countQuery(ms: number): void {
  const event = current.getStore();
  if (event !== undefined) {
    event.queries += 1;
    event.queryMs += ms;
    event.slowestQueryMs = Math.max(event.slowestQueryMs, ms);
  }
}

/** Milliseconds as logged: one decimal. */
export const tenths = (ms: number): number => Math.round(ms * 10) / 10;

/** Everything added so far, with the database's share. */
export function addedToEvent(): EventFields {
  const event = current.getStore();
  if (event === undefined) {
    return {};
  }
  const database =
    event.queries === 0
      ? {}
      : { db_queries: event.queries, db_ms: tenths(event.queryMs), db_slowest_ms: tenths(event.slowestQueryMs) };
  return { ...event.fields, ...database };
}

/** The part of a Zod error this reads: where each problem is and which rule it broke. */
interface Invalid {
  readonly issues: readonly { readonly path: readonly PropertyKey[]; readonly code: string }[];
}

/** A field as the contract spells it. Anything else in a path is a key someone sent. */
const FIELD = /^[a-z][a-z0-9_]*$/u;

function pathPart(part: PropertyKey): string {
  if (typeof part === "number") {
    return "[]";
  }
  return typeof part === "string" && FIELD.test(part) ? part : "{}";
}

/**
 * Adds which field broke the contract and which rule it broke, never the
 * value. List positions become [] so the same mistake reads the same.
 */
export function addInvalid(error: Invalid): void {
  const [first] = error.issues;
  if (first !== undefined) {
    const at = first.path.map(pathPart).join(".");
    addToEvent({ invalid_at: at === "" ? "whole_body" : at, invalid_rule: first.code });
  }
}

/**
 * Something about a request worth an issue in crash reporting though nothing
 * threw: it was slow, or the app sent what the contract refuses. Issues with
 * the same grouping are one issue.
 */
export class RequestIssue extends Error {
  readonly grouping: readonly string[];

  constructor(what: string, grouping: readonly string[]) {
    super(`${what}: ${grouping.join(" ")}`);
    this.name = "RequestIssue";
    this.grouping = grouping;
  }
}
