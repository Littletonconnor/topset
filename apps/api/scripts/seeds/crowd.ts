// Thousands of lifters made inside Postgres, for the load test: made one by one
// through the services they would take an hour. Regulars trained three days a
// week for six months, in groups of eight friends; the rest for two weeks.
// Veterans, the last of them, are at the limits: all friends with each other,
// training three days a week for six years.
import { sql } from "drizzle-orm";
import type { Database } from "../../src/db/client.ts";
import { SEED_ACTOR, seededAthleteId } from "./build.ts";

const GROUP = 8;
/** Six years, in weeks. */
const VETERAN_WEEKS = 313;
const LIFTS = ["back-squat", "barbell-bench-press", "deadlift", "overhead-press", "barbell-row"];

/** An id in the shape every row's id has: its prefix, the seeds' fixed start, then a number. */
const idOf = (prefix: string, n: ReturnType<typeof sql>) => {
  const start = seededAthleteId(0).slice("ath_".length, -10);
  return sql`${`${prefix}_${start}`} || lpad((${n})::text, 10, '0')`;
};

export interface Crowd {
  readonly lifters: number;
  /** The first of them. */
  readonly regulars: number;
  /** The last of them. */
  readonly veterans: number;
}

export async function fillLifters(db: Database, crowd: Crowd) {
  const veteran = sql`> ${crowd.lifters - crowd.veterans}`;
  const actor = sql`${JSON.stringify(SEED_ACTOR)}::jsonb`;
  const ids = Array.from({ length: crowd.lifters }, (_, index) => seededAthleteId(index + 1));
  await db.transaction(async (tx) => {
    await tx.execute(sql`create temp table crowd on commit drop as
      select n::int, id from unnest(${sql.param(ids)}::text[]) with ordinality as made (id, n)`);
    await tx.execute(sql`insert into topset.athletes
      (id, athlete_id, created_by, updated_by, display_name, tz, experience, goal, schedule, bodyweight_lb)
      select id, id, ${actor}, ${actor}, 'Lifter ' || n, 'America/Chicago', 'intermediate', 'strength',
        '{"days":["mon","wed","fri"],"session_minutes":60}'::jsonb, 150 + n % 80 from crowd`);
    await tx.execute(sql`insert into topset.friendships (athlete_id, friend_id, created_by, updated_by)
      select a.id, b.id, ${actor}, ${actor} from crowd a join crowd b on a.n <> b.n and (
        (a.n - 1) / ${GROUP} = (b.n - 1) / ${GROUP} and a.n <= ${crowd.regulars} and b.n <= ${crowd.regulars}
        or a.n ${veteran} and b.n ${veteran})`);
    await tx.execute(sql`create temp table days on commit drop as
      select row_number() over () as s, id, n, current_date - (d * 7 / 3) as day
      from crowd, lateral generate_series(0, case when n <= ${crowd.regulars} then 77 when n ${veteran} then ${VETERAN_WEEKS * 3} else 5 end) d`);
    await tx.execute(sql`insert into topset.sessions
      (id, athlete_id, created_by, updated_by, name, status, local_date, tz, started_at, ended_at, source, bodyweight_lb)
      select ${idOf("ses", sql`s`)}, id, ${actor}, ${actor}, 'Full body', 'completed', day, 'America/Chicago',
        day + interval '18 hours', day + interval '19 hours', 'app', 150 + n % 80 from days`);
    await tx.execute(sql`insert into topset.session_exercises
      (id, athlete_id, created_by, updated_by, session_id, exercise_id, position)
      select ${idOf("sex", sql`s * 5 + l`)}, id, ${actor}, ${actor}, ${idOf("ses", sql`s`)},
        (${sql.param(LIFTS)}::text[])[l], l from days, generate_series(1, 5) l`);
    await tx.execute(sql`insert into topset.sets
      (id, athlete_id, created_by, updated_by, session_exercise_id, position, type, load_lb, reps, rpe, completed_at, logged_via)
      select ${idOf("set", sql`(s * 5 + l) * 3 + p`)}, id, ${actor}, ${actor}, ${idOf("sex", sql`s * 5 + l`)}, p, 'working',
        95 + (n % 20) * 5, 5 + p, 8, day + interval '18 hours' + (l * 3 + p) * interval '3 minutes', 'row'
      from days, generate_series(1, 5) l, generate_series(1, 3) p`);
  });
  await db.execute(sql`analyze`);
}
