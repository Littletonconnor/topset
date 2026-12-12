import { describe, expect, it } from "vitest";
import { checkSwiftDiagnostics } from "./swiftDiagnostics.ts";

const FILE = "apps/ios/Packages/TopsetKit/Sources/Store/WorkoutLog.swift";

function check(text: string, file = FILE) {
  return checkSwiftDiagnostics([file], () => text).map((problem) => problem.message);
}

describe("checkSwiftDiagnostics", () => {
  it("accepts catches that report, throw or hand the error on", () => {
    const text = `
      do { try save() } catch {
          Self.log.error("Could not save")
          Diagnostics.report(error, area: "workout-log.save")
      }
      do { try a() } catch { throw SignInError(error) }
      do { try b() } catch { self.record(error) }
      do { try d() } catch { problem = error }
      do { try c() } catch APIError.unauthorized { return .needsSignIn }`;
    expect(check(text)).toEqual([]);
  });

  it("reports a catch that only logs or drops the error", () => {
    const text = `do {\n try save()\n} catch {\n  Self.log.error("Could not save: \\(error.localizedDescription)")\n}`;
    expect(check(text)).toEqual([
      expect.stringMatching(/^line 3: A catch that handles every error calls Diagnostics\.report/u),
    ]);
  });

  it("checks the keys of every note", () => {
    const text = `Diagnostics.note(\n  "set logged", area: "workout", ["rest_seconds": .int(90), "top_load": .int(225), "exerciseCount": 3])`;
    expect(check(text)).toEqual([
      expect.stringContaining('line 1: Log attribute "top_load" names "load"'),
      expect.stringContaining('line 1: Log attribute "exerciseCount" must be snake_case'),
    ]);
  });

  it("skips tests and the targets below Store, which cannot reach Diagnostics", () => {
    const text = 'do { try a() } catch { }\nDiagnostics.note("x", area: "y", ["email": .name("a")])';
    expect(check(text, "apps/ios/Packages/TopsetKit/Tests/StoreTests/WorkoutLogTests.swift")).toEqual([]);
    expect(check(text, "apps/ios/Packages/TopsetKit/Sources/DesignSystem/ExerciseIcon.swift")).toEqual([]);
    expect(check(text, "apps/ios/Packages/TopsetKit/Sources/Logging/WorkoutActivity.swift")).toHaveLength(2);
  });
});
