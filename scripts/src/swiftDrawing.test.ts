import { describe, expect, it } from "vitest";
import { checkDrawingWork, findDrawingWork } from "./swiftDrawing.ts";
import { readSources } from "./swiftSource.ts";

const FILE = "apps/ios/Packages/TopsetKit/Sources/History/LiftList.swift";

const find = (members: string, declaration = "struct LiftList: View"): string[] =>
  findDrawingWork(readSources([FILE], () => `import SwiftUI\n\n${declaration} {\n${members}\n}\n`)).map(
    ({ line, what }) => `${line} ${what}`,
  );

describe("findDrawingWork", () => {
  it("finds work in a view's body, in what the body reads, and in a function that draws", () => {
    expect(
      find(`    var body: some View {
        ForEach(lifts.sorted(by: <)) { Text($0.date.formatted(.dateTime.day())) }
    }
    private var found: [Exercise] { Catalog.search(query, in: all) }
    private func row(
        _ lift: Lift
    ) -> some View {
        Text(lift.names.formatted(.list(type: .and)))
    }`),
    ).toEqual(["5 sorts", "5 formats", "7 searches", "11 formats"]);
  });

  it("accepts work done on a tap or a change, once in an initializer, and outside a view", () => {
    const onChange = `    var body: some View {
        List { row }
            .onChange(of: query) { _, typed in results = Catalog.search(typed, in: all) }
            .onAppear { rows = lifts.sorted() }
        Button("Sort") { rows = rows.sorted() }
        Button(action: { rows = rows.sorted() }) { Text(title) }
    }
    init(_ lifts: [Lift]) { rows = lifts.sorted() }`;
    expect(find(onChange)).toEqual([]);
    expect(find("    var rows: [Lift] { lifts.sorted() }", "struct Lifts: Sendable")).toEqual([]);
  });
});

it("refuses a new place, and names those in the files that changed", () => {
  const work = [
    { file: "Old.swift", line: 3, what: "sorts" },
    { file: "New.swift", line: 9, what: "formats" },
  ];
  expect(checkDrawingWork(2, work, ["New.swift"])).toEqual([]);
  expect(checkDrawingWork(1, work, ["New.swift"]).map(({ file }) => file)).toEqual(["New.swift:9"]);
  expect(checkDrawingWork(1, work, []).map(({ file }) => file)).toEqual(["Old.swift:3", "New.swift:9"]);
});
