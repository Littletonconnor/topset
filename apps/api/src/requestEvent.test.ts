import { describe, expect, it } from "vitest";
import { z } from "zod";
import {
  addInvalid,
  addToEvent,
  addedToEvent,
  countQuery,
  inRequest,
  requestAccount,
  requestRef,
  setAccount,
} from "./requestEvent.ts";

const REF = "3f1f9a52-8c1f-4b55-9f7c-2f5f0c7f1a11";

describe("a request's event", () => {
  it("collects what is added while the request runs, with the database's share", async () => {
    const fields = await inRequest(REF, async () => {
      addToEvent({ caller: "app" });
      await Promise.resolve();
      countQuery(4.04);
      countQuery(10);
      addToEvent({ refusal: "not_found" });
      return addedToEvent();
    });
    expect(fields).toEqual({ caller: "app", refusal: "not_found", db_queries: 2, db_ms: 14, db_slowest_ms: 10 });
  });

  it("keeps two requests apart", async () => {
    const one = inRequest("a", async () => {
      addToEvent({ tool: "get_athlete" });
      await Promise.resolve();
      return { ref: requestRef(), ...addedToEvent() };
    });
    const two = inRequest("b", () => ({ ref: requestRef(), ...addedToEvent() }));
    expect([await one, two]).toEqual([{ ref: "a", tool: "get_athlete" }, { ref: "b" }]);
  });

  it("does nothing outside a request", () => {
    setAccount("ath_1");
    expect(requestAccount()).toBeNull();
    addToEvent({ caller: "app" });
    expect(addedToEvent()).toEqual({});
    expect(requestRef()).toBeUndefined();
  });

  it("names the field and the rule that failed, never the value", () => {
    const Body = z.strictObject({ sets: z.array(z.strictObject({ reps: z.number().max(100) })) });
    const parsed = Body.safeParse({ sets: [{ reps: 5 }, { reps: 4321 }] });
    const fields = inRequest(REF, () => {
      if (!parsed.success) {
        addInvalid(parsed.error);
      }
      return addedToEvent();
    });
    expect(fields).toEqual({ invalid_at: "sets.[].reps", invalid_rule: "too_big" });
  });

  it("never repeats a key that isn't the contract's own spelling", () => {
    const parsed = z.record(z.string(), z.number()).safeParse({ "Bulgarian split squat": "315" });
    const fields = inRequest(REF, () => {
      if (!parsed.success) {
        addInvalid(parsed.error);
      }
      return addedToEvent();
    });
    expect(fields).toEqual({ invalid_at: "{}", invalid_rule: "invalid_type" });
  });
});

describe("whose request it is", () => {
  it("remembers whose request it is, apart from what the log line says", () => {
    const seen = inRequest(REF, () => {
      setAccount("ath_1");
      return { account: requestAccount(), fields: addedToEvent() };
    });
    expect(seen).toEqual({ account: "ath_1", fields: {} });
  });
});
