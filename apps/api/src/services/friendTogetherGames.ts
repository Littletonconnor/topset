// The two games everyone wins or loses together: keeping the sun up, and a
// relay to the flag.
import { countingDays } from "@topset/training/gameEfforts.ts";
import { sunNow } from "@topset/training/keepSunUp.ts";
import { legMetres, relayNow } from "@topset/training/relay.ts";
import { daysBetween } from "@topset/training/weeks.ts";
import { plannedOver } from "./friendChallengePlans.ts";
import type { Game, GameTable } from "./friendGameTable.ts";
import { localDate } from "./periods.ts";

const all = (table: GameTable, outcome: "won" | "lost") =>
  new Map(table.people.map(({ member }) => [member.athleteId, outcome]));

export function playSun(table: GameTable): Game {
  const { world, challenge, people } = table;
  const span = { from: challenge.startsOn, to: challenge.endsOn };
  const context = { world, challenge, period: { kind: "sun" as const, ...span } };
  const sides = people.map(({ member, lifter, efforts }) => ({
    id: member.athleteId,
    planned: plannedOver(context, lifter),
    days: countingDays(efforts),
  }));
  // A night has passed once it has for everyone.
  const today = people.map(({ lifter }) => lifter.today).toSorted()[0] ?? span.from;
  const sun = sunNow(sides, span, today);
  return {
    now: { sun },
    sides: new Map(
      sides.map(({ id, days, planned }) => {
        const trained = Math.min(days.length, planned);
        return [id, { score: trained, trained, planned }];
      }),
    ),
    outcomes: all(table, sun.set_on === null ? "won" : "lost"),
    endedOn: sun.set_on,
  };
}

export function playRelay(table: GameTable): Game {
  const { world, challenge, people } = table;
  const days = daysBetween(challenge.startsOn, challenge.endsOn) + 1;
  // Everyone asked, so a leg doesn't grow or shrink with each answer.
  const asked = world.members.filter((m) => m.challengeId === challenge.id).length;
  const relay = relayNow(
    people.map(({ member, efforts }) => ({
      id: member.athleteId,
      leg_m: legMetres(member.usualM, days, asked),
      efforts,
    })),
  );
  const last = people
    .at(-1)
    ?.lifter.efforts()
    .find((effort) => effort.at === relay.finished_at);
  return {
    now: {},
    sides: new Map(
      people.map(({ member }, i) => {
        const { metres = 0, leg_m: leg = null, baton = false } = relay.legs[i] ?? {};
        return [member.athleteId, { score: Math.round(metres), metres, leg_m: leg, baton }];
      }),
    ),
    outcomes: all(table, relay.finished_at === null ? "lost" : "won"),
    endedOn: relay.finished_at === null ? null : (last?.local_date ?? localDate(table.now, "UTC")),
  };
}
