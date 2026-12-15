// Reads what `scripts/xcode.sh sweep` prints into a CI job log: each
// screenshot as base64 between "ios: shot-begin <name>" and
// "ios: shot-end <name>", and each screen's accessibility audit as text
// between "ios: audit-begin <name>" and "ios: audit-end <name>". GitHub puts
// a timestamp in front of every log line, and a byte-order mark in front of
// the first line of each chunk it stored; both are dropped.

export interface SweepShot {
  /** "home-dark-largest": screen, appearance, text size. */
  readonly name: string;
  readonly jpeg: Buffer;
}

export interface SweepAudit {
  readonly name: string;
  /** One issue per line, "- contrast: \"Log set\"". */
  readonly issues: readonly string[];
}

export interface SweepLog {
  readonly shots: readonly SweepShot[];
  readonly audits: readonly SweepAudit[];
  /** Any other "ios: " line, such as the screenshot count or perf medians. */
  readonly notes: readonly string[];
}

const TIMESTAMP = /^\uFEFF?\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z /;
const MARKER = /^ios: (shot|audit)-(begin|end) (\S+)$/;

interface Open {
  readonly kind: "shot" | "audit";
  readonly name: string;
  readonly lines: string[];
}

interface Collected {
  readonly shots: SweepShot[];
  readonly audits: SweepAudit[];
}

function finish(block: Open, into: Collected): void {
  if (block.kind === "shot") {
    into.shots.push({ name: block.name, jpeg: Buffer.from(block.lines.join(""), "base64") });
  } else {
    into.audits.push({ name: block.name, issues: block.lines.filter((issue) => issue.trim() !== "") });
  }
}

/** Opens, closes or adds to a block; returns the block still open after `line`. */
function onMarker(line: string, open: Open | null, into: Collected): Open | null | undefined {
  const marker = MARKER.exec(line);
  if (marker === null) {
    return undefined;
  }
  const [, kind = "", edge = "", name = ""] = marker;
  if (edge === "begin") {
    return { kind: kind === "shot" ? "shot" : "audit", name, lines: [] };
  }
  if (open?.kind === kind && open.name === name) {
    finish(open, into);
  }
  return null;
}

export function readSweepLog(log: string): SweepLog {
  const collected: Collected = { shots: [], audits: [] };
  const notes: string[] = [];
  let open: Open | null = null;
  for (const raw of log.split("\n")) {
    const line = raw.replace(TIMESTAMP, "").trimEnd();
    const next = onMarker(line, open, collected);
    if (next !== undefined) {
      open = next;
    } else if (open === null) {
      if (line.startsWith("ios: ")) {
        notes.push(line.slice("ios: ".length));
      }
    } else {
      open.lines.push(line);
    }
  }
  return { ...collected, notes };
}
