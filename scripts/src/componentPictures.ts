// A component drawn another way, without its new pictures. Only a Mac can
// draw a component and compare it with its reviewed picture, so on Linux the
// change passed, main's iPhone run failed, and every server release waited for
// it. This finds which components each change to the design system can reach,
// from the names in the code, and asks for their pictures, or for the author's
// word that they still look the same.
import { createHash } from "node:crypto";
import type { WordChange } from "./changedWords.ts";
import type { Problem } from "./problem.ts";
import type { Sources, SwiftFile } from "./swiftSource.ts";
import type { SwiftMember } from "./swiftMembers.ts";
import { swiftCode } from "./swiftText.ts";

const KIT = "apps/ios/Packages/TopsetKit/";
const DESIGN = `${KIT}Sources/DesignSystem/`;
const GALLERY = `${DESIGN}ComponentGallery`;
export const PICTURES = `${KIT}Tests/DesignSystemTests/Baselines/`;
/** Files changed since their pictures were drawn that still draw the same, each with the code this was said of. */
export const SAME_FILE = `${PICTURES}same.json`;

/** The code alone, so a comment or a line broken elsewhere changes nothing. */
const bare = (text: string): string => swiftCode(text).replaceAll(/\s+/g, "");
/** Strings are drawn too, and `swiftCode` drops them. */
const said = (text: string): string[] => text.replaceAll(/^\s*\/\/.*$/gm, "").match(/"[^"\n]*"/g) ?? [];

export function parseSame(text: string): Record<string, string> {
  const parsed: unknown = JSON.parse(text);
  if (typeof parsed !== "object" || parsed === null) {
    throw new Error(`${SAME_FILE} holds one object: file names and the code each was the same at.`);
  }
  return Object.fromEntries(Object.entries(parsed).map(([file, code]) => [file, String(code)]));
}

/** What a file draws with, as a short name for it. */
export function drawnCode(text: string): string {
  return createHash("sha256")
    .update(JSON.stringify([bare(text), said(text)]))
    .digest("hex")
    .slice(0, 12);
}

/** A generated token added changes no picture until a component uses it, and that component's file says so. */
function onlyAdds(before: string, now: string): boolean {
  const lines = new Set(now.split("\n"));
  return before.split("\n").every((line) => lines.has(line));
}

/** Added to an Apple type under a name Apple's own types have too, so the name says nothing. */
const APPLE_NAMES = new Set(["init", "center"]);

/** A type that no other type is around. */
const isType = ({ owner, path }: SwiftMember): boolean => owner === null && !path.includes(".");

/**
 * What finds a member from elsewhere. A type inside another, and a member, are reached through the type around
 * them; what another type's file adds, as `Landscape.podium` in Podium.swift, only by its own name.
 */
function nameFor(member: SwiftMember, file: string, declaredIn: ReadonlyMap<string, string>): string {
  const outer = (member.path.split(".")[0] ?? "").trim();
  const isAtHome =
    declaredIn.get(outer) === file || (declaredIn.has(outer) && file.slice(DESIGN.length).startsWith(outer));
  return isType(member) || isAtHome ? outer : `.${member.name}`;
}

/** Which design system files each name comes from: its type, or what it adds to someone else's type. */
function homes(files: readonly SwiftFile[]): ReadonlyMap<string, readonly string[]> {
  const declaredIn = new Map(
    files.flatMap(({ file, members }) => members.filter(isType).map(({ name }) => [name, file] as const)),
  );
  const found = new Map<string, string[]>();
  for (const { file, members } of files) {
    const shared = members.filter(({ isPrivate, name }) => !isPrivate && !APPLE_NAMES.has(name));
    for (const name of new Set(shared.map((member) => nameFor(member, file, declaredIn)))) {
      found.set(name, [...(found.get(name) ?? []), file]);
    }
  }
  return found;
}

/** The gallery's properties by name, each with its code. */
function galleryViews(texts: readonly string[]): ReadonlyMap<string, string> {
  return new Map(
    texts.flatMap((text) =>
      text.split(/(?=\n {4}(?:@MainActor )?(?:private )?static (?:var|func) )/).flatMap((part) => {
        const name = /^\n {4}(?:@MainActor )?(?:private )?static (?:var|func) (\w+)/.exec(part)?.[1];
        return name === undefined ? [] : [[name, part] as const];
      }),
    ),
  );
}

/** Each name, and again with its dot where it is asked of something: ".cardSurface". */
const names = (code: string): string[] => code.match(/\.?\w+/g)?.flatMap((name) => [name, name.replace(".", "")]) ?? [];

/** The design system files behind each gallery entry's picture. */
export function pictureSources(sources: Sources, read: (file: string) => string): ReadonlyMap<string, Set<string>> {
  return new Map(trace(sources, read).map(({ id, files }) => [id, files]));
}

interface Traced {
  readonly id: string;
  readonly files: Set<string>;
  /** The gallery's own code for it. */
  readonly shown: string;
}

function trace({ swift }: Sources, read: (file: string) => string): Traced[] {
  const design = swift.filter(({ file }) => file.startsWith(DESIGN));
  const gallery = design.filter(({ file }) => file.startsWith(GALLERY));
  const parts = design.filter(({ file }) => !file.startsWith(GALLERY));
  const homeOf = homes(parts);
  const byFile = new Map(parts.map((each) => [each.file, each]));
  const views = galleryViews(gallery.map(({ file }) => read(file)));
  const entries = gallery.flatMap(({ file }) =>
    read(file)
      .split(/\bEntry\(\s*(?=id:)/)
      .slice(1)
      .flatMap((text) => {
        const id = /^id: "([\w-]+)"/.exec(text)?.[1];
        return id === undefined ? [] : [[id, text.split("\n        ]")[0] ?? ""] as const];
      }),
  );
  return entries.map(([id, text]) => {
    const files = new Set<string>();
    const seen = new Set<string>();
    const shown = [text];
    const waiting = names(swiftCode(text));
    const follow = (name: string): void => {
      const view = views.get(name) ?? "";
      shown.push(view);
      waiting.push(...names(swiftCode(view)));
      for (const file of (homeOf.get(name) ?? []).filter((each) => !files.has(each))) {
        files.add(file);
        waiting.push(...names(byFile.get(file)?.code ?? ""));
      }
    };
    for (let name = waiting.pop(); name !== undefined; name = waiting.pop()) {
      if (!seen.has(name)) {
        seen.add(name);
        follow(name);
      }
    }
    return { id, files, shown: drawnCode(shown.join("\n")) };
  });
}

export interface PictureChange extends WordChange {
  /** `SAME_FILE`: what the author said draws the same, and at which code. */
  readonly same: Readonly<Record<string, string>>;
}

export function checkComponentPictures(
  sources: Sources,
  read: (file: string) => string,
  { changed, before, same }: PictureChange,
): Problem[] {
  const redrawn = new Set(changed.filter((file) => file.startsWith(PICTURES)));
  const moved = changed.filter((file) => {
    if (!file.startsWith(DESIGN) || !sources.swift.some((each) => each.file === file)) {
      return false;
    }
    const [had, now] = [before(file), read(file)];
    return (
      had !== "" &&
      drawnCode(had) !== drawnCode(now) &&
      same[file.slice(DESIGN.length)] !== drawnCode(now) &&
      !(file.includes("/Generated/") && onlyAdds(had, now))
    );
  });
  if (moved.length === 0) {
    return [];
  }
  const entries = trace(sources, read).filter(
    ({ id }) => !["light", "dark"].every((look) => redrawn.has(`${PICTURES}${id}-${look}.png`)),
  );
  const shownBefore = new Map(
    trace(sources, (file) => (changed.includes(file) ? before(file) : read(file))).map(({ id, shown }) => [id, shown]),
  );
  return moved.flatMap((file) => {
    const stale = entries
      .filter(({ id, files, shown }) =>
        // A component added to the gallery has no picture yet, and needs none to pass.
        file.startsWith(GALLERY) ? shownBefore.has(id) && shownBefore.get(id) !== shown : files.has(file),
      )
      .map(({ id }) => id);
    const listed = stale.length > 6 ? [...stale.slice(0, 6), `${stale.length - 6} more`] : stale;
    return stale.length === 0
      ? []
      : [
          {
            file,
            message:
              `Draws ${listed.join(" and ")}, and their reviewed pictures are as they were, so main's iPhone run fails ` +
              `if one looks different, and server releases wait for it. Delete the light and dark picture of each ` +
              `that does, in ${PICTURES}: the iOS run draws the new ones and prints them in its log, to commit. ` +
              `If every other one looks the same, say so: \`pnpm pictures:same ${file}\`.`,
          },
        ];
  });
}
