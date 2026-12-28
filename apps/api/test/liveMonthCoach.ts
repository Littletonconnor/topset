// The one time an AI shows up in LiveMonthTests' month.
import { randomBytes, randomUUID } from "node:crypto";
import { ConnectionID } from "@topset/schema/ids.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { aiConnections } from "../src/db/connections.ts";
import { ALL_SCOPES, userCaller } from "../src/services/caller.ts";
import type { Deps } from "../src/services/caller.ts";
import { connectionCaller } from "../src/services/connections.ts";
import { newId } from "../src/services/ids.ts";
import { PERCENT_BLOCK } from "./coachPrograms.ts";
import { mcpAs } from "./mcpClient.ts";

/** An AI the lifter has just connected, allowed everything. */
export async function connectLiveAi(deps: Deps, athleteId: AthleteID) {
  const lifter = userCaller(athleteId);
  const id = newId("con", ConnectionID);
  await deps.db.insert(aiConnections).values({
    id,
    athleteId,
    createdBy: lifter.actor,
    updatedBy: lifter.actor,
    client: "claude",
    displayName: "Claude",
    oauthClientId: `client_${randomBytes(6).toString("hex")}`,
    scopes: [...ALL_SCOPES],
    autoAccept: "off",
    saveReports: true,
    sharesHealth: false,
    postsToHome: false,
  });
  const caller = await connectionCaller(deps, lifter, id);
  if (caller === null) {
    throw new Error("The connection was just made");
  }
  return mcpAs(deps, caller);
}

/** An AI sends the coach's four weeks of percents, as the lifter pasted them. */
export async function sendCoachProgram(deps: Deps, athleteId: AthleteID): Promise<unknown> {
  const ai = await connectLiveAi(deps, athleteId);
  return ai.call("propose_program", {
    program: PERCENT_BLOCK,
    as_written: true,
    reason: "Your coach's four weeks, as written.",
    idempotency_key: randomUUID(),
  });
}
