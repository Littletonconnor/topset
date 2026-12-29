// Whether an app built against one version of the API still works with another.
// Takes two copies of openapi.json, the one frozen when that app shipped and
// today's, and says what would break it: an answer it can't read, or a request
// the server now turns down.
import type { ApiDocument, Json, Operation, Side } from "./apiDocument.ts";
import { bodyOf, child, followed, list, typesOf, valuesOf, variantsOf } from "./apiDocument.ts";

/** Lists every app version reads one item at a time, leaving out what it doesn't know (KnownList.swift and its like). */
const SKIPS_UNKNOWN: ReadonlySet<string> = new Set([
  "Challenges.invites",
  "Challenges.running",
  "Challenges.past",
  "Challenges.trophies",
  "ChallengeResult.trophies",
  "FriendPage.trophies",
  "Leader.trophies",
  "FriendLeaderboard.records",
  "FriendsMonth.awards",
  "AutomaticChallenges.challenges",
  "AutomaticChallenges.wins",
  "InsightList.insights",
  "ProposalList.proposals",
  "SessionList.sessions",
  "SessionChanges.sessions",
]);

interface Check {
  /** Whoever writes the value, and whoever reads it: an app reads answers, the server reads requests. */
  readonly written: Side;
  readonly read: Side;
  readonly at: string;
  /** A request's field the server no longer has is turned down; an answer's extra field is left unread. */
  readonly isRequest: boolean;
  /** Inside a list the app skips new items of, a new value costs only that item. */
  readonly skipsNew: boolean;
  readonly seen: ReadonlySet<string>;
}

/** A variant of the reader's that takes the writer's, matched on its name or its tag. */
function takes(check: Check, variant: Json): boolean {
  const { node } = followed(check.read);
  const readers = variantsOf(node).length > 0 ? variantsOf(node) : [node];
  return readers.some(
    (each) =>
      problems({
        ...check,
        skipsNew: false,
        written: { ...check.written, node: variant },
        read: { ...check.read, node: each },
      }).length === 0,
  );
}

function objectProblems(check: Check): string[] {
  const { written, read } = check;
  const [has, wants] = [child(written.node, "properties"), child(read.node, "properties")];
  const [given, needed] = [new Set(list(written.node, "required")), list(read.node, "required")];
  const missing = needed.filter((key) => !given.has(key)).map((key) => `${check.at}.${String(key)} can be missing`);
  const gone = check.isRequest
    ? Object.keys(has).filter((key) => !(key in wants) && read.node.additionalProperties === false)
    : [];
  const fields = Object.keys(wants).filter((key) => key in has);
  return [
    ...missing,
    ...gone.map((key) => `${check.at}.${key} is no longer taken`),
    ...fields.flatMap((key) =>
      problems({
        ...check,
        written: { doc: written.doc, node: child(has, key) },
        read: { doc: read.doc, node: child(wants, key) },
        at: `${check.at}.${key}`,
      }),
    ),
  ];
}

/** A value with named forms: each one sent has to be one the reader knows. */
function formProblems(check: Check): string[] {
  const variants = variantsOf(check.written.node);
  const sent = variants.length > 0 ? variants : [check.written.node];
  return !check.skipsNew && sent.some((variant) => !takes(check, variant)) ? [`${check.at} has a new form`] : [];
}

function valueProblems(check: Check, known: unknown[]): string[] {
  const fresh = valuesOf(check.written.node)?.filter((value) => !known.includes(value)) ?? ["any text"];
  return check.skipsNew ? [] : fresh.map((value) => `${check.at} can be ${JSON.stringify(value)}`);
}

const items = ({ doc, node }: Side): Side => ({ doc, node: child(node, "items") });

function itemProblems(check: Check): string[] {
  return problems({
    ...check,
    skipsNew: check.skipsNew || (!check.isRequest && SKIPS_UNKNOWN.has(check.at)),
    written: items(check.written),
    read: items(check.read),
    at: `${check.at}[]`,
  });
}

function typeProblems(check: Check): string[] {
  const [types, taken] = [typesOf(check.written.node), typesOf(check.read.node)];
  const isTaken = (type: string) => taken.includes(type) || (type === "integer" && taken.includes("number"));
  if (taken.length > 0 && (types.length === 0 || !types.every(isTaken))) {
    return [`${check.at} changed from ${taken.join(" or ")} to ${types.join(" or ") || "anything"}`];
  }
  if (types.includes("array")) {
    return itemProblems(check);
  }
  return types.includes("object") ? objectProblems(check) : [];
}

/** What a reader can't take of everything a writer may send. */
function problems(check: Check): string[] {
  const [written, read] = [followed(check.written), followed(check.read)];
  const pair = `${written.name ?? ""}>${read.name ?? ""}`;
  if (check.seen.has(pair)) {
    return [];
  }
  const isNamed = written.name !== null && read.name !== null;
  const here = {
    ...check,
    written,
    read,
    at: read.name ?? check.at,
    seen: isNamed ? new Set([...check.seen, pair]) : check.seen,
  };
  if (variantsOf(written.node).length > 0 || variantsOf(read.node).length > 0) {
    return formProblems(here);
  }
  const known = valuesOf(read.node);
  return known === null ? typeProblems(here) : valueProblems(here, known);
}

const compare = (written: Side, read: Side, isRequest: boolean): string[] =>
  problems({ written, read, at: isRequest ? "body" : "answer", isRequest, skipsNew: false, seen: new Set() });
const side = (doc: ApiDocument, part: unknown): Side => ({ doc, node: bodyOf(part) });

type Call = readonly [ApiDocument, Operation];

/** One call the released app makes, against the one today's server takes. */
function callProblems([released, was]: Call, [today, now]: Call): string[] {
  const sent = new Set(was.parameters.map(({ name }) => name));
  const asked = now.parameters.filter(({ name, required }) => required && !sent.has(name));
  const answers = Object.keys(now.responses).filter((status) => status.startsWith("2"));
  return [
    ...asked.map(({ name }) => `${name} is now required`),
    ...compare(side(released, was.requestBody), side(today, now.requestBody), true),
    ...answers.flatMap((status) =>
      status in was.responses
        ? compare(side(today, now.responses[status]), side(released, was.responses[status]), false)
        : [`answers ${status}, which it doesn't expect`],
    ),
  ];
}

/** Every call the released app makes that today's server would fail, or answer with something it can't read. */
export function breaks(released: ApiDocument, today: ApiDocument): string[] {
  return Object.entries(released.paths).flatMap(([path, methods]) =>
    Object.entries(methods).flatMap(([method, was]) => {
      const now = today.paths[path]?.[method];
      const found = now === undefined ? ["gone"] : callProblems([released, was], [today, now]);
      return found.map((problem) => `${method.toUpperCase()} ${path}: ${problem}`);
    }),
  );
}
