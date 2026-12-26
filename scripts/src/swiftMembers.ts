// The types and members a Swift file declares, read from its text because no
// Swift compiler on Linux can build a file that imports SwiftUI or SwiftData.
// It reads what this repository writes, not all of Swift.
import { swiftCode } from "./swiftText.ts";

export interface SwiftMember {
  /** The type it belongs to; null for a type itself. */
  readonly owner: string | null;
  /** That type with the types around it, "WeekStacks.Peg", or a type's own full name. */
  readonly path: string;
  /** The word that declares it: `var`, `let`, `func`, `case`, `init`, or `struct` and the like for a type. */
  readonly kind: string;
  /** Used on the type itself, as `.warmup` or `Gear.items`: an enum's case, or a static member. */
  readonly isStatic: boolean;
  /** Declared in an extension of its type, not in the type itself. */
  readonly isAdded: boolean;
  readonly name: string;
  /** Types named where it says what it is: `[Item]` in `var items: [Item]`, what a function returns. */
  readonly types: readonly string[];
  /** The same, each with the types written before it: "WeekStacks.Peg". */
  readonly refs: readonly string[];
  /** Its declaration: the line up to it, then what follows its name, for a function up to its last parameter. */
  readonly line: string;
  readonly rest: string;
  readonly isPublic: boolean;
  /** Only its own file may use it. */
  readonly isPrivate: boolean;
}

interface Scope {
  readonly kind: string;
  readonly path: string;
  readonly name: string;
  readonly isPublic: boolean;
}

const PIECE =
  /[{}]|\b(struct|class|enum|extension|actor|protocol)\s+([A-Z][\w.]*)|\b(var|let|func|case)\s+`?(\w+)`?|(?<!\.)\b(init)\b(?=\??[(<])|\b(public|open|private|fileprivate|package|static)\b(?!\()/g;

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
  return (said?.[1] ?? said?.[2] ?? "").match(/\b[A-Z][\w.]*/g) ?? [];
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
  holder: { scope: Scope; access: string | null; isStatic: boolean },
): SwiftMember[] {
  const [piece] = match;
  const keyword = match[3] ?? match[5] ?? "";
  const name = match[4] ?? keyword;
  const { scope, access } = holder;
  const refs = declaredTypes(code, keyword, match.index + piece.length);
  const types = refs.flatMap((ref) => ref.match(/\b[A-Z]\w*/g) ?? []);
  const isPublic = memberIsPublic(access, keyword, scope);
  const isPrivate = access === "private" || access === "fileprivate";
  const names = keyword === "case" ? caseNames(code, match.index) : [name];
  const isStatic = holder.isStatic || keyword === "case";
  const line = code.slice(code.lastIndexOf("\n", match.index) + 1, match.index);
  const start = match.index + piece.length;
  const isCalled = keyword === "func" || keyword === "init";
  const rest = code.slice(start, isCalled ? pastCall(code, start) : start + 300);
  const isAdded = scope.kind === "extension";
  return names.map((each) => ({
    name: each,
    line,
    rest,
    isAdded,
    owner: scope.name,
    path: scope.path,
    kind: keyword,
    isStatic,
    types,
    refs,
    isPublic,
    isPrivate,
  }));
}

/** Where the reader is: the types and bodies it is inside, and the type whose brace comes next. */
class Reader {
  readonly members: SwiftMember[] = [];
  // A null scope is a body: what it declares is local, not a member.
  private readonly scopes: (Scope | null)[] = [];
  private opening: Scope | null = null;
  private access: string | null = null;
  private isStatic = false;
  private readonly code: string;

  constructor(code: string) {
    this.code = code;
  }

  read(match: RegExpExecArray): void {
    const [piece, kind, typeName, keyword, , init, word] = match;
    if (word !== undefined) {
      this.isStatic ||= word === "static";
      this.access = word === "static" ? this.access : word;
      return;
    }
    if (kind !== undefined && typeName !== undefined) {
      this.openType(kind, typeName);
    } else if ((keyword ?? init) === undefined) {
      this.brace(piece);
    } else {
      this.addMembers(match);
    }
    this.access = null;
    this.isStatic = false;
  }

  private openType(kind: string, typeName: string): void {
    const isPublic = isOpen(this.access);
    const name = shortName(typeName);
    const path = [...this.scopes.flatMap((scope) => scope?.path ?? []).slice(-1), typeName].join(".");
    this.opening = { kind, name, path, isPublic };
    if (!this.scopes.includes(null) && kind !== "extension") {
      const none = { types: [], refs: [], line: "", rest: "", isAdded: false, isStatic: false, isPrivate: false };
      this.members.push({ ...none, owner: null, name, path, kind, isPublic });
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
      this.members.push(...membersAt(this.code, match, { scope, access: this.access, isStatic: this.isStatic }));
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
