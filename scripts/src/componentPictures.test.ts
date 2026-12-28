import { describe, expect, it } from "vitest";
import { PICTURES, checkComponentPictures, drawnCode, parseSame, pictureSources } from "./componentPictures.ts";
import { readSources } from "./swiftSource.ts";

const DESIGN = "apps/ios/Packages/TopsetKit/Sources/DesignSystem/";
const GALLERY = `public enum ComponentGallery {
    @MainActor public static var entries: [Entry] {
        [
            Entry(id: "month", view: AnyView(month)),
            Entry(
                id: "row", view: AnyView(row)),
        ]
    }

    @MainActor private static var month: some View {
        MonthPlates(leading: 1).framed()
    }

    @MainActor private static var row: some View {
        RowIcon("star")
    }
}
`;
const FILES = {
  "ComponentGallery.swift": GALLERY,
  "MonthPlates.swift": `public struct MonthPlates: View {\n    let leading: Int\n    // Centred.\n    var body: some View { PlateColor.blue }\n}\n`,
  "PlateColor.swift": "enum PlateColor {\n    static let blue = 1\n}\n",
  "View+Framed.swift": "extension View {\n    func framed() -> some View { padding(4) }\n}\n",
  "RowIcon.swift": `struct RowIcon: View {\n    var body: some View { Text(verbatim: "One") }\n}\n`,
};

function check(edited: Partial<typeof FILES>, redrawn: readonly string[] = [], same: Record<string, string> = {}) {
  const now: Record<string, string> = Object.fromEntries(
    Object.entries({ ...FILES, ...edited }).map(([name, text]) => [DESIGN + name, text]),
  );
  const was: Record<string, string> = Object.fromEntries(
    Object.entries(FILES).map(([name, text]) => [DESIGN + name, text]),
  );
  const read = (file: string): string => now[file] ?? "";
  const change = {
    changed: [...Object.keys(edited).map((name) => DESIGN + name), ...redrawn.map((name) => PICTURES + name)],
    before: (file: string) => was[file] ?? "",
    same,
  };
  return checkComponentPictures(readSources(Object.keys(now), read), read, change).map(({ message }) =>
    message.slice(0, message.indexOf(",")),
  );
}

describe("checkComponentPictures", () => {
  it("follows each picture to the files that draw it", () => {
    const read = (file: string): string => Object.entries(FILES).find(([name]) => DESIGN + name === file)?.[1] ?? "";
    const sources = pictureSources(
      readSources(
        Object.keys(FILES).map((name) => DESIGN + name),
        read,
      ),
      read,
    );
    const names = [...sources].map(([id, files]) => [
      id,
      [...files].map((file) => file.slice(DESIGN.length)).toSorted(),
    ]);
    expect(names).toEqual([
      ["month", ["MonthPlates.swift", "PlateColor.swift", "View+Framed.swift"]],
      ["row", ["RowIcon.swift"]],
    ]);
  });

  it("asks for the pictures of what a change draws, directly or through another file", () => {
    expect(check({ "PlateColor.swift": "enum PlateColor {\n    static let blue = 2\n}\n" })).toEqual(["Draws month"]);
    expect(check({ "RowIcon.swift": FILES["RowIcon.swift"].replace("One", "Two") })).toEqual(["Draws row"]);
  });

  it("asks for a gallery component whose own content changed, and only that one", () => {
    expect(check({ "ComponentGallery.swift": GALLERY.replace("leading: 1", "leading: 2") })).toEqual(["Draws month"]);
  });

  it("accepts new or deleted pictures, both light and dark", () => {
    const edited = { "PlateColor.swift": "enum PlateColor {\n    static let blue = 2\n}\n" };
    expect(check(edited, ["month-light.png", "month-dark.png"])).toEqual([]);
    expect(check(edited, ["month-light.png"])).toEqual(["Draws month"]);
  });

  it("accepts a comment, a line broken elsewhere, and the author's word until the next change", () => {
    const moved = FILES["MonthPlates.swift"]
      .replace("// Centred.", "// In the middle.")
      .replace("{ Plate", "{\n Plate");
    expect(check({ "MonthPlates.swift": moved })).toEqual([]);
    const renamed = FILES["MonthPlates.swift"].replaceAll("leading", "first");
    expect(check({ "MonthPlates.swift": renamed }, [], { "MonthPlates.swift": drawnCode(renamed) })).toEqual([]);
    expect(check({ "MonthPlates.swift": renamed }, [], { "MonthPlates.swift": "older" })).toEqual(["Draws month"]);
  });
});

it("reads the file of what looks the same", () => {
  expect(parseSame('{"A.swift": "abc"}')).toEqual({ "A.swift": "abc" });
  expect(() => parseSame("3")).toThrow("one object");
});
