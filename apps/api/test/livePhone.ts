// What Topset's own database on the booted simulator holds, read from outside
// the app: the only way to tell every set is really on the phone, not only on
// the screen. Names are SwiftData's: Z, then the property in capitals.
import { execFileSync } from "node:child_process";
import { globSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";

const APP = "app.topset.Topset";

/** Topset's folders on the simulator: its own, then the App Group's. */
function folders(): string[] {
  return ["data", "groups"].flatMap((kind) =>
    execFileSync("xcrun", ["simctl", "get_app_container", "booted", APP, kind], { encoding: "utf8" })
      .split("\n")
      .map((line) => line.slice(line.indexOf("/")).trim())
      .filter((line) => line.startsWith("/")),
  );
}

function openPhone(): DatabaseSync {
  const [file] = folders().flatMap((folder) => globSync(`${folder}/Library/Application Support/default.store`));
  if (file === undefined) {
    throw new Error("Topset has no database on the simulator");
  }
  return new DatabaseSync(file, { readOnly: true });
}

export interface PhoneHolds {
  readonly workouts: number;
  readonly sets: number;
  /** Sets of a workout still running. */
  readonly running: number;
  readonly doubted: number;
  readonly programs: readonly unknown[];
  readonly names: readonly unknown[];
  /** Each lift's best estimated max and next weight, in pounds. */
  readonly lifts: readonly unknown[];
}

/** Counts of what is saved, and every lift's figures. */
export function phoneHolds(): PhoneHolds {
  const phone = openPhone();
  try {
    const one = (sql: string) => Number(Object.values(phone.prepare(sql).get() ?? {})[0] ?? 0);
    const setsOf = (status: string) =>
      one(`select count(*) from ZWORKOUTSET s join ZWORKOUTEXERCISE e on s.ZEXERCISE = e.Z_PK
        join ZWORKOUT w on e.ZWORKOUT = w.Z_PK where s.ZCOMPLETEDAT is not null and w.ZSTATUSRAW = '${status}'`);
    return {
      workouts: one("select count(*) from ZWORKOUT where ZSTATUSRAW = 'completed'"),
      sets: setsOf("completed"),
      running: setsOf("in_progress"),
      doubted: one("select count(*) from ZWORKOUTSET where ZLOADINDOUBT = 1"),
      programs: phone.prepare("select ZNAME name, ZSTATUSRAW status, ZSTARTEDON started from ZPROGRAM").all(),
      names: phone.prepare("select ZNAME name, count(*) n from ZWORKOUT group by ZNAME").all(),
      lifts: phone
        .prepare("select ZEXERCISEID id, ZBESTE1RMLB best, ZNEXTLOADLB next from ZEXERCISESTATS order by ZEXERCISEID")
        .all(),
    };
  } finally {
    phone.close();
  }
}
