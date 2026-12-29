// The page behind a program sent to a friend: the whole program with names
// people typed made safe, and what Messages shows for the link.
import { ExerciseID, AthleteID, ProgramID } from "@topset/schema/ids.ts";
import { Prescription } from "@topset/schema/program.ts";
import { expect, it } from "vitest";
import { newId } from "../services/ids.ts";
import { dose, programLinkPage } from "./programLinkPage.ts";
import { sentPage } from "./sentPage.ts";

const slot = (fields: object): Prescription =>
  Prescription.parse({
    slot_key: "upper.1",
    exercise_id: ExerciseID.parse("barbell-bench-press"),
    sets: 3,
    reps: { min: 6, max: 8 },
    target: { kind: "rpe" },
    ...fields,
  });

it("writes each lift's sets with its reps, time or distance", () => {
  expect(dose(slot({}))).toBe("3 × 6–8");
  expect(dose(slot({ reps: { min: 5, max: 5 } }))).toBe("3 × 5");
  expect(dose(slot({ reps: null, target: { kind: "time", seconds: 30, max_seconds: 45 } }))).toBe("3 × 30–45 s");
  expect(dose(slot({ reps: null, target: { kind: "distance", meters: 40 } }))).toBe("3 × 40 m");
  expect(dose(slot({ reps: null, sets: 1 }))).toBe("1 set");
});

it("lists every day, greets with the sender's first name and escapes what they typed", () => {
  const sent = programLinkPage(
    {
      code: "ABCDEF1234",
      id: newId("ath", AthleteID),
      name: "connor <Lee>",
      programId: newId("prg", ProgramID),
      sentAt: new Date("2026-12-28T15:00:00Z"),
      plan: {
        name: "Strength & Size",
        goal: "strength",
        weeks: 8,
        deload: null,
        ramp: true,
        schedule: "set_days",
        progression: { kind: "double", miss_limit: 2, miss_action: "hold" },
        days: [{ day_key: "upper", name: "Upper", weekday: "mon", prescriptions: [slot({})] }],
        exercises: [],
      },
    },
    "/images/links/ABCDEF1234?v=1",
  );
  const { html } = sentPage(sent, undefined);
  expect(html).toContain("<h1>Train Strength &amp; Size with Connor</h1>");
  expect(html).toContain("<h2>Upper</h2>");
  expect(html).toContain("<span>3 × 6–8</span>");
  expect(html).toContain('og:description" content="1 day a week, 8 weeks"');
  expect(html).toContain('href="topset://p/ABCDEF1234"');
  expect(html).toContain('og:image" content="https://mcp.gettopset.app/images/links/ABCDEF1234?v=1"');
  expect(html).not.toContain("Lee");
});
