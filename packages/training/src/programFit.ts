// Does a program fit the lifter's week? Days, time, equipment, limits, sets
// per muscle, muscles to bring up and lifts that start new, in that order.
// Each problem carries one fix where one exists; nothing blocks starting.
// The phone heads every program review with it and validate_program returns
// it to the lifter's AI.
import { focusRows, limitRows, newLiftRow, volumeRow } from "./fitBody.ts";
import type { FitDay, FitInput, FitResult, FitRow, FitWeekday } from "./fitTypes.ts";

const WEEKDAYS: readonly FitWeekday[] = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"];
const WEEKDAY_NAMES: Readonly<Record<FitWeekday, string>> = {
  mon: "Monday",
  tue: "Tuesday",
  wed: "Wednesday",
  thu: "Thursday",
  fri: "Friday",
  sat: "Saturday",
  sun: "Sunday",
};
const SHORT = (day: FitWeekday): string => WEEKDAY_NAMES[day].slice(0, 3);

const ok = (check: FitRow["check"], title: string, detail: string): FitRow => ({
  check,
  title,
  detail,
  status: "ok",
  fix: null,
});
const fix = (check: FitRow["check"], title: string, text: { detail: string; fix: string | null }): FitRow => ({
  check,
  title,
  detail: text.detail,
  status: "fix",
  fix: text.fix,
});

function setDaysRow(days: readonly FitDay[], mine: readonly FitWeekday[]): FitRow {
  const used = days.flatMap((day) => (day.weekday === null ? [] : [day.weekday]));
  const twice = used.find((weekday, i) => used.indexOf(weekday) !== i);
  if (twice !== undefined) {
    return fix("days", "Days", { detail: `Two days fall on ${WEEKDAY_NAMES[twice]}.`, fix: "Move one to another day" });
  }
  if (mine.length > 0 && days.length > mine.length) {
    return fix("days", "Days", { detail: `${days.length} days a week. You train ${mine.length}.`, fix: "Drop a day" });
  }
  const off = mine.length === 0 ? undefined : days.find((day) => day.weekday !== null && !mine.includes(day.weekday));
  if (off !== undefined && off.weekday !== null) {
    const free = mine.find((weekday) => !used.includes(weekday));
    const move = free === undefined ? null : `Move ${off.name} to ${WEEKDAY_NAMES[free]}`;
    return fix("days", "Days", {
      detail: `${off.name} is on ${WEEKDAY_NAMES[off.weekday]}, not one of your days.`,
      fix: move,
    });
  }
  const sorted = WEEKDAYS.filter((weekday) => used.includes(weekday)).map(SHORT);
  return ok("days", "Days", `${days.length} a week${sorted.length > 0 ? `: ${sorted.join(", ")}` : ""}`);
}

function daysRow(input: FitInput): FitRow {
  const mine = input.lifter.weekdays;
  if (input.schedule === "set_days") {
    return setDaysRow(input.days, mine);
  }
  if (mine.length > 0 && input.days.length > mine.length) {
    return fix("days", "Days", {
      detail: `${input.days.length} days a week. You train ${mine.length}.`,
      fix: "Drop a day",
    });
  }
  return ok("days", "Days", `${input.days.length} a week, any days`);
}

function timeRow(input: FitInput): FitRow {
  const limit = input.lifter.session_minutes;
  const mins = input.days.map((day) => day.minutes);
  const [low, high] = [Math.min(...mins), Math.max(...mins)];
  const span = low === high ? `${low}` : `${low}–${high}`;
  if (limit === null) {
    return ok("time", "Time", `About ${span} min a day`);
  }
  const long = input.days.filter((day) => day.minutes > limit).toSorted((a, b) => b.minutes - a.minutes);
  const worst = long[0];
  if (worst === undefined) {
    return ok("time", "Time", `About ${span} min a day. Yours are ${limit}.`);
  }
  const more = long.length > 1 ? ` and ${long.length - 1} more` : "";
  const sets = worst.exercises.reduce((sum, item) => sum + item.sets, 0);
  const drop = sets === 0 ? 0 : Math.ceil((worst.minutes - limit) / (worst.minutes / sets));
  const change = drop > 0 && drop < sets ? `Drop ${drop} ${drop === 1 ? "set" : "sets"} from ${worst.name}` : null;
  return fix("time", "Time", {
    detail: `About ${worst.minutes} min on ${worst.name}${more}. Yours are ${limit}.`,
    fix: change,
  });
}

function kitRow(input: FitInput): FitRow | null {
  if (input.gym === null) {
    return null;
  }
  const short = input.days.flatMap((day) =>
    day.exercises.filter((item) => item.removed === true || item.missing_equipment.length > 0),
  );
  // A lift the lifter took out says more than one that only lacks a machine, so it is named first.
  const removed = short.filter((item) => item.removed === true);
  const first = removed[0] ?? short[0];
  if (first === undefined) {
    return ok("kit", "Equipment", `All in ${input.gym.name}`);
  }
  const lacking = short.length - Math.max(1, removed.length);
  const more = lacking > 0 ? ` ${lacking} more ${lacking === 1 ? "needs" : "need"} what ${input.gym.name} lacks.` : "";
  if (removed.length > 0) {
    const others = removed.length - 1;
    const out = others > 0 ? ` ${others} more ${others === 1 ? "isn't" : "aren't"} either.` : "";
    return fix("kit", "Equipment", {
      detail: `${first.name} isn't in ${input.gym.name}.${out}${more}`,
      fix: `Swap ${first.name}`,
    });
  }
  const needs = first.missing_equipment.map((item) => item.replaceAll("_", " ")).join(", ");
  return fix("kit", "Equipment", { detail: `${first.name} needs ${needs}.${more}`, fix: `Swap ${first.name}` });
}

/** The fit check for one program draft. */
export function programFit(input: FitInput): FitResult {
  const kit = kitRow(input);
  const rows: FitRow[] = [
    daysRow(input),
    timeRow(input),
    ...(kit === null ? [] : [kit]),
    ...limitRows(input),
    volumeRow(input),
    ...focusRows(input),
    ...newLiftRow(input),
  ];
  const toFix = rows.filter((row) => row.status === "fix").length;
  return {
    fits: toFix === 0,
    to_fix: toFix,
    headline: toFix === 0 ? "Fits your week" : `${toFix} ${toFix === 1 ? "thing" : "things"} to fix`,
    rows,
  };
}
