import { describe, expect, it } from "vitest";
import { SWIFT_MODELS } from "../scripts/swiftModelSpecs.ts";
import type { SwiftModelSpec } from "../scripts/swiftModelSpecs.ts";
import { swiftModel } from "../scripts/swiftModels.ts";

const spec = (schema: string): SwiftModelSpec => {
  const found = SWIFT_MODELS.find((entry) => entry.schema === schema);
  if (found === undefined) {
    throw new Error(`${schema} is not generated`);
  }
  return found;
};

const property = (source: string, name: string): string | undefined =>
  source
    .split("\n")
    .find((line) => new RegExp(`var ${name}: `).test(line))
    ?.trim();

describe("swiftModel", () => {
  it("flattens objects, stores enums raw and uses the overrides' names and defaults", () => {
    const gym = swiftModel(spec("GymSpec"));
    expect(property(gym, "dumbbellMinLb")).toBe("public var dumbbellMinLb: Double = 5");
    expect(property(gym, "equipmentRaw")).toBe("var equipmentRaw: [String] = []");
    expect(property(gym, "platesLb")).toBe("public var platesLb: [Double] = []");
    expect(gym).toContain("@Attribute(.unique) public var id: String");
  });

  it("makes nullable fields optional and instants dates, and leaves row meta out", () => {
    const connection = swiftModel(spec("AiConnection"));
    expect(property(connection, "revokedAt")).toBe("public var revokedAt: Date? = nil");
    expect(connection).not.toMatch(/createdBy|athleteId|var rev:/);
  });

  it("stores what no rule fits, such as a list of objects, as JSON", () => {
    expect(property(swiftModel(spec("AthleteProfile")), "limitsData")).toBe("var limitsData: Data? = nil");
  });

  it("gives every stored property a default, so SwiftData can add new ones to an existing store", () => {
    for (const model of SWIFT_MODELS) {
      const stored = swiftModel(model)
        .split("\n")
        .filter((line) => /^ {4}(public )?var /.test(line));
      expect(
        stored.filter((line) => !line.includes(" = ")),
        model.className,
      ).toEqual([]);
    }
  });

  it("refuses an override that names a field the schema doesn't have", () => {
    const stale = { ...spec("GymSpec"), fields: { "dumbbells.min_kg": { name: "x" } } };
    expect(() => swiftModel(stale)).toThrow(/dumbbells\.min_kg/);
  });
});
