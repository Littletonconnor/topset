// pnpm db:demo: makes the demo lifters' accounts in production and rebuilds
// their training from scratch, dated from today. The "Seed demo lifters"
// workflow runs it; run it again any time to reset them.
//
// Needs DATABASE_URL (the database the API uses) and SUPABASE_SECRET_KEY.
// SUPABASE_URL defaults to the project's own. Each lifter signs in on the
// phone with their email and the 6-digit code Topset sends to it, except the
// directory reviewers' account, which gets REVIEW_PASSWORD (at least 12
// characters) and is skipped while that is unset.
import { openDatabase } from "../src/db/client.ts";
import { athleteIdForUser } from "../src/services/auth.ts";
import { supabasePasswordSetter, supabaseUserFinder } from "../src/services/supabaseAuth.ts";
import { DEMO_LIFTERS, reseedDemoLifter } from "./seeds/demo.ts";

const SUPABASE_URL = process.env.SUPABASE_URL ?? "https://wizgcgxtvqrfspurqakd.supabase.co";

async function main(): Promise<number> {
  const url = process.env.DATABASE_URL;
  const secretKey = process.env.SUPABASE_SECRET_KEY;
  if (url === undefined || url === "" || secretKey === undefined || secretKey === "") {
    console.error("db:demo: set DATABASE_URL and SUPABASE_SECRET_KEY.");
    return 2;
  }
  const password = process.env.REVIEW_PASSWORD ?? "";
  if (password !== "" && password.length < 12) {
    console.error("db:demo: REVIEW_PASSWORD needs at least 12 characters.");
    return 2;
  }
  const findUser = supabaseUserFinder(`${SUPABASE_URL}/auth/v1`, secretKey);
  const setPassword = supabasePasswordSetter(`${SUPABASE_URL}/auth/v1`, secretKey);
  const lifters = DEMO_LIFTERS.filter((lifter) => lifter.password === undefined || password !== "");
  if (lifters.length < DEMO_LIFTERS.length) {
    console.log("db:demo: REVIEW_PASSWORD is unset, so the reviewers' account is left as it is.");
  }
  const database = openDatabase({ url, poolMax: 2 });
  const today = new Date().toISOString().slice(0, 10);
  try {
    // One lifter at a time, so the output reads in order.
    await lifters.reduce<Promise<unknown>>(
      async (previous, lifter) =>
        previous.then(async () => {
          const userId = await findUser(lifter.email);
          if (lifter.password !== undefined) {
            await setPassword(userId, password);
          }
          const athleteId = athleteIdForUser(userId);
          await reseedDemoLifter({ db: database.db, now: () => new Date() }, lifter, { athleteId, today });
          console.log(`db:demo: ${lifter.email} (${lifter.name}): ${lifter.about}.`);
          return lifter;
        }),
      Promise.resolve(),
    );
  } finally {
    await database.close();
  }
  console.log(`db:demo: seeded as of ${today}. Signed-in phones: sign out and back in to see the new data.`);
  return 0;
}

process.exitCode = await main();
