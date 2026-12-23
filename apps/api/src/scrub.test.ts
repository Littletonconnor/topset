import { describe, expect, it } from "vitest";
import { scrubText } from "./scrub.ts";

describe("scrubText", () => {
  it("drops the values a failed query carried and keeps the stack after them", () => {
    const stack = 'Error: Failed query: insert into "topset"."sets" values ($1)\nparams: 225,8\n    at save (a.ts:1:2)';
    expect(scrubText(stack)).toBe(
      'Error: Failed query: insert into "topset"."sets" values ($1) params: [dropped]\n    at save (a.ts:1:2)',
    );
  });

  it("drops the body a JSON error quotes", () => {
    let message = "";
    try {
      JSON.parse("Bench felt heavy");
    } catch (error) {
      message = error instanceof Error ? error.message : "";
    }
    expect(message).toContain("Bench");
    expect(scrubText(message)).toBe("[dropped] is not valid JSON");
  });

  it.each([
    ['invalid input syntax for type integer: "left knee"', 'invalid input syntax for type integer: "[dropped]"'],
    ["no lifter with sam.lee+gym@example.com here", "no lifter with [email] here"],
    ["user 6f9619ff-8b86-d011-b42d-00c04fc964ff is gone", "user [uuid] is gone"],
    ["no row ses_01JEXAMPLE0000000000000000", "no row [id]"],
    ["refused eyJhbGciOi.eyJzdWIi.c2lnbmF0dXJl", "refused [token]"],
  ])("takes the lifter out of %s", (message, scrubbed) => {
    expect(scrubText(message)).toBe(scrubbed);
  });

  it("keeps the names a fix needs", () => {
    const message = 'duplicate key value violates unique constraint "sets_pkey"';
    expect(scrubText(message)).toBe(message);
  });
});
