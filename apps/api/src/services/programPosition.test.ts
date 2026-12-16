import { describe, expect, it } from "vitest";
import type { LoggedSession } from "./history.ts";
import { todayOf } from "./programPosition.ts";

const TODAY = "2026-12-15";
const pushA = { date: TODAY, day_key: "push-a", name: "Push A" };
const logged = (date: string): LoggedSession => ({
  id: "ses_1",
  local_date: date,
  status: "completed",
  bodyweight_lb: null,
  day_key: "push-a",
  exercises: [],
});

describe("todayOf", () => {
  it("is done once a workout dated today has synced", () => {
    expect(todayOf(null, [logged(TODAY)], TODAY)).toMatchObject({ status: "done", day_key: "push-a" });
  });

  it("is planned when today's program day isn't logged, and says a live workout shows once finished", () => {
    const today = todayOf(pushA, [logged("2026-12-12")], TODAY);
    expect(today).toMatchObject({ status: "planned", day_key: "push-a" });
    expect(today.display).toContain("once it's finished");
  });

  it("is rest when the next session is another day", () => {
    expect(todayOf({ ...pushA, date: "2026-12-16" }, [], TODAY).status).toBe("rest");
  });
});
