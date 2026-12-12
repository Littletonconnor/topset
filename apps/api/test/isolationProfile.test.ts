// One athlete can never read or change another's profile, settings, gyms, AI
// connections or feedback. Ana and Ben are seeded identically, so they share row ids.
import { AthleteProfile, GymSpec, SettingsSpec } from "@topset/schema/athlete.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { FeedbackID } from "@topset/schema/ids.ts";
import { ToolError } from "@topset/schema/mcp/envelope.ts";
import { ListFeedbackOutput } from "@topset/schema/mcp/readFeedback.ts";
import { getAthlete, saveAthlete } from "../src/services/athletes.ts";
import { listFeedback, saveFeedback } from "../src/services/feedback.ts";
import { userCaller } from "../src/services/caller.ts";
import { listConnections, revokeConnection, setConnectionPreferences } from "../src/services/connectionPreferences.ts";
import { deleteGym, listGyms, saveGym } from "../src/services/gyms.ts";
import { savedReports } from "../src/services/savedReports.ts";
import { getSettings, saveSettings } from "../src/services/settings.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SaveReportOutput } from "@topset/schema/mcp/writeLog.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { mcpAs } from "./mcpClient.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;
const ana = userCaller(seededAthleteId(1));
const ben = userCaller(seededAthleteId(2));

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: ana.athleteId, name: "Ana" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
});

afterAll(async () => {
  await database.drop();
});

describe("profile writes", () => {
  it("change only the caller's own profile", async () => {
    const before = await getAthlete(database.deps, ana);
    if (before === null) {
      throw new Error("week3 seeds Ana");
    }
    await saveAthlete(database.deps, ben, { ...AthleteProfile.parse(before), display_name: "Ben again" });
    expect((await getAthlete(database.deps, ana))?.display_name).toBe("Ana");
    expect((await getAthlete(database.deps, ben))?.display_name).toBe("Ben again");
  });

  it("store settings and gyms sent under another athlete's ids as the caller's own", async () => {
    const [anaSettings, [anaGym]] = await Promise.all([getSettings(database.deps, ana), listGyms(database.deps, ana)]);
    if (anaSettings === null || anaGym === undefined) {
      throw new Error("week3 seeds settings and a gym");
    }
    await saveSettings(database.deps, ben, { ...SettingsSpec.parse(anaSettings), rest_compound_s: 300 });
    expect((await getSettings(database.deps, ana))?.rest_compound_s).toBe(anaSettings.rest_compound_s);
    expect((await getSettings(database.deps, ben))?.rest_compound_s).toBe(300);

    await saveGym(database.deps, ben, { ...GymSpec.parse(anaGym), name: "Ben's garage" });
    expect((await listGyms(database.deps, ana)).map((gym) => gym.name)).not.toContain("Ben's garage");
  });

  it("cannot delete another athlete's gym", async () => {
    const [anaGym] = await listGyms(database.deps, ana);
    const benOwn = await listGyms(database.deps, ben);
    if (anaGym === undefined) {
      throw new Error("week3 seeds a gym");
    }
    // Ben deletes his own row under the shared id; Ana's stays.
    await deleteGym(database.deps, ben, anaGym.id);
    expect((await listGyms(database.deps, ana)).map((gym) => gym.id)).toContain(anaGym.id);
    expect(benOwn.length).toBeGreaterThan(0);
  });
});

describe("saved reports", () => {
  it("list only the caller's", async () => {
    const mcp = mcpAs(database.deps, await connectAi(database.deps, ana.athleteId));
    const saved = okOf(
      await mcp.call("save_report", {
        kind: "weekly",
        period: "last_week",
        headline: "Every lift moved up",
        lifts: [{ exercise_id: "back-squat", comment: "Up again at the same effort." }],
        next: "Same plan this week.",
        ...write(),
      }),
      SaveReportOutput,
    );
    const anaReports = (await savedReports(database.deps, ana, null)).map((report) => report.report_id);
    const benReports = (await savedReports(database.deps, ben, null)).map((report) => report.report_id);
    expect(anaReports).toContain(saved.report.id);
    expect(benReports).not.toContain(saved.report.id);
  });
});

describe("AI connections", () => {
  it("are listed, set and revoked only by their own lifter", async () => {
    const claude = await connectAi(database.deps, ana.athleteId);
    const id = claude.connection?.connectionId;
    if (id === undefined) {
      throw new Error("connectAi makes a connection");
    }
    expect((await listConnections(database.deps, ben)).map((connection) => connection.id)).not.toContain(id);
    const preferences = { auto_accept: "session_adjustments", save_reports: false, shares_health: false } as const;
    expect(await setConnectionPreferences(database.deps, ben, { id, preferences })).toBeNull();
    expect(await revokeConnection(database.deps, ben, id)).toBe(false);
    const still = (await listConnections(database.deps, ana)).find((connection) => connection.id === id);
    expect(still).toMatchObject({ auto_accept: "off", revoked_at: null });
  });
});

describe("feedback", () => {
  it("is stored under the sender even when another lifter already used its id, and only the developer lists it", async () => {
    const spec = {
      id: FeedbackID.parse("fbk_01JQ0000000000000000000077"),
      body: "Same id, two lifters.",
      app_version: "1.0 (1)",
      device: "iPhone17,1 · iOS 26.2",
      screen: null,
      sent_at: "2026-12-15T19:00:00.000Z",
    };
    expect(await saveFeedback(database.deps, ana, spec)).toBeNull();
    expect(await saveFeedback(database.deps, ben, { ...spec, body: "Ben's words." })).toBeNull();
    expect(ToolError.parse(await listFeedback(database.deps, ben, { limit: 10 })).error.code).toBe("not_owner");
    const listed = ListFeedbackOutput.parse(
      await listFeedback(database.deps, { ...ana, developer: true }, { limit: 10 }),
    );
    const bodies = Object.fromEntries(listed.feedback.map((item) => [item.athlete_id, item.body]));
    expect(bodies).toEqual({ [ana.athleteId]: "Same id, two lifters.", [ben.athleteId]: "Ben's words." });
  });
});
