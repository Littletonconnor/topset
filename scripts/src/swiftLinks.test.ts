import { describe, expect, it } from "vitest";
import { problemsIn } from "./swiftKit.ts";
import { checkSwiftLinks } from "./swiftLinks.ts";

const list = (link: string): string => `struct People: View {\n    var body: some View {\n        ${link}\n    }\n}`;
const held = list("NavigationLink {\n            PersonScreen()\n        } label: { Text(name) }");
const screen = "struct PersonScreen: View {\n    var body: some View { LiftRow() }\n}";
const row = "struct LiftRow: View {\n    var body: some View { NavigationLink(value: LiftRoute()) { Text(name) } }\n}";

const check = (people: string, person = screen, lift = row): string[] =>
  problemsIn(checkSwiftLinks, {
    "Sources/Friends/People.swift": people,
    "Sources/Friends/PersonScreen.swift": person,
    "Sources/Friends/LiftRow.swift": lift,
  });

describe("checkSwiftLinks", () => {
  it.each([held, list("NavigationLink(destination: PersonScreen()) { Text(name) }")])(
    "finds a held screen whose rows link by value",
    (people) => {
      expect(check(people)).toEqual([
        expect.stringMatching(/People\.swift: This link holds PersonScreen, which links by value \(LiftRow\.swift\)/),
      ]);
    },
  );

  it.each([
    list("Text(name).navigationDestination(item: $opened) { PersonScreen(id: $0) }"),
    list("Text(name).navigationDestination(isPresented: $shows) { if let id { PersonScreen(id: id) } }"),
    `${list("Text(name).navigationDestination(item: $opened) { page($0) }")}
extension People { func page(_ id: String) -> some View { PersonScreen(id: id) } }`,
  ])("finds a screen opened from state whose rows link by value", (people) => {
    expect(check(people)).toEqual([
      expect.stringMatching(/People\.swift: This page opens from state PersonScreen, which links by value/),
    ]);
  });

  it("finds a link whose value is handed to a drawing", () => {
    const rack = "struct LiftRow: View {\n    var body: some View { Rack(opens: .page { LiftRoute(id: $0) }) }\n}";
    expect(check(held, screen, rack)).toHaveLength(1);
  });

  it("tells a screen's view from one of the same name inside another type", () => {
    const nested = `struct Other: View {\n    struct LiftRow: View {}\n    var body: some View { NavigationLink(value: 1) {} }\n}`;
    expect(check(held, screen, nested)).toEqual([]);
  });

  it("accepts the screen opened by value", () => {
    expect(check(list("NavigationLink(value: PersonRoute()) { Text(name) }"))).toEqual([]);
  });

  it("accepts a held screen that links nowhere", () => {
    expect(check(held, screen, "struct LiftRow: View {\n    var body: some View { Text(name) }\n}")).toEqual([]);
  });

  it("accepts links inside a sheet with a stack of its own", () => {
    const sheet =
      "struct LiftRow: View {\n    var body: some View { NavigationStack { NavigationLink(value: LiftRoute()) { Text(name) } } }\n}";
    expect(check(held, screen, sheet)).toEqual([]);
  });
});
