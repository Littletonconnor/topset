import { describe, expect, it } from "vitest";
import { swiftMembers } from "./swiftMembers.ts";

function read(text: string) {
  return swiftMembers(text).map(({ owner, name, types, isPublic, isPrivate }) =>
    [owner ?? "-", name, types.join(" "), isPublic ? "public" : "", isPrivate ? "private" : ""].join("|"),
  );
}

describe("swiftMembers", () => {
  it("reads a type's members with what they hold or return, and skips what a body declares", () => {
    const text = `
      public struct Gear {
          public let items: [Item]
          var count = 3
          private let bar = Bar()
          public func find(_ name: String, in list: (Int) -> Int) async throws -> Item? {
              let found = items.first
              return found
          }
          public struct Item { public var id: String { "x" } }
      }`;
    expect(read(text)).toEqual([
      "-|Gear||public|",
      "Gear|items|Item|public|",
      "Gear|count|||",
      "Gear|bar|Bar||private",
      "Gear|find|Item|public|",
      "-|Item||public|",
      "Item|id|String|public|",
    ]);
  });

  it("gives enum cases, protocols and extensions their type's access", () => {
    const text = `
      public enum Kind { case a, b(Int, String), c }
      public extension Kind { var title: String { "" } }
      extension Kind { func plain() {} }`;
    expect(read(text)).toEqual([
      "-|Kind||public|",
      "Kind|a||public|",
      "Kind|b||public|",
      "Kind|c||public|",
      "Kind|title|String|public|",
      "Kind|plain|||",
    ]);
  });

  it("reads inits, static members and what an extension adds, each under its type's full name", () => {
    const text = `
      struct Week {
          struct Peg { static let none = 0; init?(of day: Int) {} }
      }
      extension Week.Peg { func lift() {} }`;
    const members = swiftMembers(text).filter(({ owner }) => owner !== null);
    expect(members.map(({ path, kind, name, isStatic, isAdded }) => ({ path, kind, name, isStatic, isAdded }))).toEqual(
      [
        { path: "Week.Peg", kind: "let", name: "none", isStatic: true, isAdded: false },
        { path: "Week.Peg", kind: "init", name: "init", isStatic: false, isAdded: false },
        { path: "Week.Peg", kind: "func", name: "lift", isStatic: false, isAdded: true },
      ],
    );
  });
});
