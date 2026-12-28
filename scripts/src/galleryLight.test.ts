import { expect, test } from "vitest";
import { checkGalleryLight } from "./galleryLight.ts";

const DESIGN = "apps/ios/Packages/TopsetKit/Sources/DesignSystem/";

function check(gallery: string) {
  const files: Record<string, string> = {
    [`${DESIGN}WeekLoadBar.swift`]:
      "struct WeekLoadBar: View {\n init(plates: [Plate], light: TrailLight = .init(at: .now)) {}\n}",
    [`${DESIGN}PlainRow.swift`]: "struct PlainRow: View {}",
    [`${DESIGN}ComponentGallery+Pictures.swift`]: gallery,
  };
  return checkGalleryLight(Object.keys(files), (file) => files[file] ?? "");
}

test("a gallery picture lit by the clock is refused", () => {
  expect(check("WeekLoadBar(plates: [.init(name: name(1))]).cardSurface()")).toHaveLength(1);
});

test("one that states its light passes, and so does a component with none", () => {
  expect(check("WeekLoadBar(plates: [.init(name: name(1))], light: .day)\nPlainRow()")).toEqual([]);
});
