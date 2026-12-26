// Lifters who send each other their programs, for the tests of running the
// same program with a friend. Each is a fresh week3 lifter.
import type { ProgramTogether } from "@topset/schema/friendProgram.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import type { ProgramID } from "@topset/schema/ids.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import type { Failure } from "../src/services/failures.ts";
import { joinSharedProgram, putProgramLink } from "../src/services/friendPrograms.ts";
import { friendsTab } from "../src/services/friendReads.ts";
import { newId } from "../src/services/ids.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";

/** The value, or a thrown failure. */
export function ok<Value>(value: Value | Failure): Value {
  if (isFailure(value)) {
    throw new Error(value.error.message);
  }
  return value;
}

let codes = 0;

/** What the tests do, on the database `deps` names once it is made. */
export function programWorld(deps: () => Deps) {
  const lifter = async (name: string): Promise<Caller> => {
    const id = newId("ath", AthleteID);
    await seedWeek3(deps(), { id, name });
    return userCaller(id);
  };
  const running = async (caller: Caller): Promise<ProgramID> => {
    const found = await getActiveProgram(deps(), caller);
    if (found === null) {
      throw new Error("week3 seeds an active program");
    }
    return found.program.id;
  };
  const send = async (caller: Caller, programId?: ProgramID): Promise<string> => {
    codes += 1;
    const code = `T${String(codes).padStart(9, "0")}`;
    ok(await putProgramLink(deps(), caller, { programId: programId ?? (await running(caller)), code }));
    return code;
  };
  /** Two lifters whose programs run together: Ben sent his, Ana started hers from it. */
  const pair = async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    const code = await send(ben);
    ok(await joinSharedProgram(deps(), ana, { code, programId: await running(ana) }));
    return { ana, ben, code };
  };
  const together = async (caller: Caller): Promise<ProgramTogether | null> =>
    (await friendsTab(deps(), caller)).together;
  return { lifter, running, send, pair, together };
}
