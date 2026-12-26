import { afterEach, describe, expect, it, vi } from "vitest";
import { withoutSwift } from "./withoutSwift.ts";

describe("withoutSwift", () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it.each([
    { platform: "linux", isCi: false, code: 1, says: "start it with" },
    { platform: "darwin", isCi: false, code: 0, says: "skipped" },
    { platform: "darwin", isCi: true, code: 1, says: "needs Docker" },
  ])("exits $code on $platform, in CI: $isCi", ({ platform, isCi, code, says }) => {
    const wrote = vi.spyOn(process.stderr, "write").mockReturnValue(true);
    expect(withoutSwift(platform, isCi)).toBe(code);
    expect(wrote).toHaveBeenCalledWith(expect.stringContaining(says));
  });
});
