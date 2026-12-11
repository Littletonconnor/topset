import { SessionID } from "@topset/schema/ids.ts";
import { describe, expect, it } from "vitest";
import { newId, ulid } from "./ids.ts";

describe("ulid", () => {
  it("encodes time then randomness in 26 Crockford characters", () => {
    expect(ulid(0, new Uint8Array(10))).toBe("0".repeat(26));
    expect(ulid(1_765_429_200_000, new Uint8Array(10).fill(255))).toBe("01KC5WFH40ZZZZZZZZZZZZZZZZ");
  });

  it("sorts by time", () => {
    const random = new Uint8Array(10);
    expect(ulid(1000, random) < ulid(1001, random)).toBe(true);
  });
});

describe("newId", () => {
  it("makes ids of the typed-id schema it is given", () => {
    expect(newId("ses", SessionID)).toMatch(/^ses_[0-9A-HJKMNP-TV-Z]{26}$/);
  });
});
