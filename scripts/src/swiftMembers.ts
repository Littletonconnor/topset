// The types and members a Swift file declares, read from its text because no
// Swift compiler on Linux can build a file that imports SwiftUI or SwiftData.
// It reads what this repository writes, not all of Swift.
import { swiftCode } from "./swiftText.ts";

export interface SwiftMember {
  /** The type it belongs to; null for a type itself. */
  readonly owner: string | null;
  readonly name: string;
  /** Types named where it says what it is: `[Item]` in `var items: [Item]`, what a function returns. */
  readonly types: readonly string[];
  readonly isPublic: boolean;
  /** Only its own file may use it. */
  readonly isPrivate: boolean;
}

interface Scope {
  readonly kind: string;
  readonly name: string;
  readonly isPublic: boolean;
}

const PIECE =
  /[{}]|\b(struct|class|enum|extension|actor|protocol)\s+([A-Z][\w.]*)|\b(var|let|func|case)\s+`?(\w+)`?|\b(public|open|private|fileprivate|package)\b(?!\()/g;

/** The index just past the parenthesis that closes the first one at or after `from`. */
function pastCall(code: string, from: number): number {
  let depth = 0;
  for (let at = code.indexOf("(", from); at !== -1 && at < code.length; at += 1) {
    if (code[at] === "(") {
      depth += 1;
    }
    if (code[at] === ")") {
      depth -= 1;
    }
    if (depth === 0) {
      return at + 1;
    }
  }
  return code.length;
}

/** The type names in what a declaration says it holds or returns. */
function declaredTypes(code: string, keyword: string, end: number): string[] {
  if (keyword === "case") {
    return [];
  }
  const rest = code.slice(keyword === "func" ? pastCall(code, end) : end).slice(0, 300);
  const said =
    keyword === "func"
      ? /^\s*(?:async\s*)?(?:throws\s*)?->\s*([^{\n]*)/.exec(rest)
      : /^\s*(?::\s*([^={\n]*)|=\s*([A-Z]\w*)\()/.exec(rest);
  return (said?.[1] ?? said?.[2] ?? "").match(/\b[A-Z]\w*/g) ?? [];
}

/** Every name in `case a, b(Int), c`. */
function caseNames(code: string, start: number): string[] {
  const line = code.slice(start).split("\n", 1)[0] ?? "";
  const names = line.replace(/^case\s+/, "").replaceAll(/\((?:[^()]|\([^()]*\))*\)/g, "");
  return names.split(",").flatMap((part) => /^\s*`?(\w+)/.exec(part)?.[1] ?? []);
}

const isOpen = (access: string | null): boolean => access === "public" || access === "open";

/** A member with no access word of its own has its protocol's or extension's; so does an enum's case. */
function memberIsPublic(access: string | null, keyword: string, scope: Scope): boolean {
  const inherits = scope.kind === "protocol" || scope.kind === "extension" || keyword === "case";
  return isOpen(access) || (access === null && inherits && scope.isPublic);
}

const shortName = (name: string): string => name.slice(name.lastIndexOf(".") + 1);

/** The members one `var`, `let`, `func` or `case` declares, in the type that holds it. */
function membersAt(
  code: string,
  match: RegExpExecArray,
  holder: { scope: Scope; access: string | null },
): SwiftMember[] {
  const [piece] = match;
  const keyword = match[3] ?? "";
  const name = match[4] ?? "";
  const { scope, access } = holder;
  const types = declaredTypes(code, keyword, match.index + piece.length);
  const isPublic = memberIsPublic(access, keyword, scope);
  const isPrivate = access === "private" || access === "fileprivate";
  const names = keyword === "case" ? caseNames(code, match.index) : [name];
  return names.map((each) => ({ owner: scope.name, name: each, types, isPublic, isPrivate }));
}

/** Where the reader is: the types and bodies it is inside, and the type whose brace comes next. */
class Reader {
  readonly members: SwiftMember[] = [];
  // A null scope is a body: what it declares is local, not a member.
  private readonly scopes: (Scope | null)[] = [];
  private opening: Scope | null = null;
  private access: string | null = null;
  private readonly code: string;

  constructor(code: string) {
    this.code = code;
  }

  read(match: RegExpExecArray): void {
    const [piece, kind, typeName, keyword, , word] = match;
    if (word !== undefined) {
      this.access = word;
      return;
    }
    if (kind !== undefined && typeName !== undefined) {
      this.openType(kind, shortName(typeName));
    } else if (keyword === undefined) {
      this.brace(piece);
    } else {
      this.addMembers(match);
    }
    this.access = null;
  }

  private openType(kind: string, name: string): void {
    const isPublic = isOpen(this.access);
    this.opening = { kind, name, isPublic };
    if (!this.scopes.includes(null) && kind !== "extension") {
      this.members.push({ owner: null, name, types: [], isPublic, isPrivate: false });
    }
  }

  private brace(piece: string): void {
    if (piece === "{") {
      this.scopes.push(this.opening);
    } else {
      this.scopes.pop();
    }
    this.opening = null;
  }

  private addMembers(match: RegExpExecArray): void {
    const scope = this.scopes.at(-1);
    if (scope && this.opening === null && !this.scopes.includes(null)) {
      this.members.push(...membersAt(this.code, match, { scope, access: this.access }));
    }
  }
}

export function swiftMembers(text: string): SwiftMember[] {
  const code = swiftCode(text);
  const reader = new Reader(code);
  for (const match of code.matchAll(PIECE)) {
    reader.read(match);
  }
  return reader.members;
}
