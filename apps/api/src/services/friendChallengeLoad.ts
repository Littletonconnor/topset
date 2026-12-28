// Loads the caller's challenges with every member, their names and time
// zones, and the frozen plans and stored results under them, in a fixed
// number of queries however many challenges there are.
import { and, eq, inArray, ne } from "drizzle-orm";
import type { ChallengeKind } from "@topset/schema/challenges.ts";
import type { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { challengeResults } from "../db/challengeResults.ts";
import { challengePlays } from "../db/challengePlays.ts";
import { challengeMembers, challengePlans, challenges } from "../db/challenges.ts";
import type { RunInput } from "@topset/training/runRecords.ts";
import type { Caller, Deps } from "./caller.ts";
import { mileRuns } from "./friendMileRuns.ts";

type StoredChallenge = typeof challenges.$inferSelect;
export type ChallengeRow = Omit<StoredChallenge, "kind"> & { readonly kind: ChallengeKind };
export type MemberRow = typeof challengeMembers.$inferSelect;
export type ResultRow = typeof challengeResults.$inferSelect;

export type PlayRow = typeof challengePlays.$inferSelect;

/** What a member planned in one week, as it stood when that week began. */
export interface FrozenPlan {
  readonly days: number;
  /** Working sets; null in weeks frozen before races counted sets. */
  readonly sets: number | null;
}

export interface ChallengeWorld {
  readonly challenges: readonly ChallengeRow[];
  /** Every member row of those challenges, declined ones included. */
  readonly members: readonly MemberRow[];
  readonly people: ReadonlyMap<AthleteID, { name: string; tz: string }>;
  /** Frozen plans by `${athleteId}:${challengeId}:${weekOf}`. */
  readonly plans: ReadonlyMap<string, FrozenPlan>;
  readonly results: readonly ResultRow[];
  /** Every play in the games people play by hand. */
  readonly plays: readonly PlayRow[];
  /** Everyone's runs with their splits, on the days of a fastest mile; empty without one. */
  readonly runs: ReadonlyMap<AthleteID, readonly RunInput[]>;
}

export const planKey = (athleteId: AthleteID, challengeId: ChallengeID, weekOf: string) =>
  `${athleteId}:${challengeId}:${weekOf}`;

/** A week together, from before 24 December 2026, is no longer played: what is left of one shows nowhere. */
export const isPlayed = (challenge: StoredChallenge): challenge is StoredChallenge & ChallengeRow =>
  challenge.kind !== "both";

/** The challenges the caller is in or was invited to, and has not declined. */
export async function loadChallengeWorld(deps: Deps, caller: Caller): Promise<ChallengeWorld> {
  const mine = await deps.db
    .select({ id: challengeMembers.challengeId })
    .from(challengeMembers)
    .where(and(eq(challengeMembers.athleteId, caller.athleteId), ne(challengeMembers.state, "declined")));
  const ids = mine.map((row) => row.id);
  if (ids.length === 0) {
    return {
      challenges: [],
      members: [],
      people: new Map(),
      plans: new Map(),
      results: [],
      plays: [],
      runs: new Map(),
    };
  }
  const everyMember = deps.db
    .select({ id: challengeMembers.athleteId })
    .from(challengeMembers)
    .where(inArray(challengeMembers.challengeId, ids));
  const [stored, members, plans, results, plays, named] = await Promise.all([
    deps.db.select().from(challenges).where(inArray(challenges.id, ids)),
    deps.db.select().from(challengeMembers).where(inArray(challengeMembers.challengeId, ids)),
    deps.db.select().from(challengePlans).where(inArray(challengePlans.challengeId, ids)),
    deps.db.select().from(challengeResults).where(inArray(challengeResults.challengeId, ids)),
    deps.db.select().from(challengePlays).where(inArray(challengePlays.challengeId, ids)),
    deps.db
      .select({ id: athletes.id, name: athletes.displayName, tz: athletes.tz })
      .from(athletes)
      .where(inArray(athletes.id, everyMember)),
  ]);
  const rows = stored.filter(isPlayed);
  return {
    challenges: rows,
    members,
    people: new Map(named.map((row) => [row.id, { name: row.name, tz: row.tz }])),
    plans: new Map(
      plans.map((p) => [planKey(p.athleteId, p.challengeId, p.weekOf), { days: p.planned, sets: p.plannedSets }]),
    ),
    results,
    plays,
    runs: await mileRuns(deps, caller, { challenges: rows, members }),
  };
}
