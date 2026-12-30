// A one-off tweak to one planned session: which day it touches, and the diff
// the card draws. It writes no version; the phone pre-fills that session with it.
import type { DiffItem } from "@topset/schema/audit.ts";
import type { AdjustOp } from "@topset/schema/changes.ts";
import type { Prescription, ProgramDay } from "@topset/schema/program.ts";
import { snapLoad } from "@topset/training/loads.ts";
import type { GymInput } from "@topset/training/types.ts";
import type { z } from "zod";
import { exerciseById, unknownExercise } from "./catalog.ts";
import { loadText, plural, shortDate } from "./display.ts";
import { addFromDay } from "./addFromDay.ts";
import { wholeDayProblem } from "./adjustmentChecks.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { exerciseName } from "./programDisplay.ts";

type Item = z.infer<typeof DiffItem>;

const totalSets = (items: readonly Prescription[]): number => items.reduce((n, item) => n + item.sets, 0);

function slotsFor(day: ProgramDay, slotKey: string | undefined, index: number): Prescription[] | Failure {
  if (slotKey === undefined) {
    return day.prescriptions;
  }
  const found = day.prescriptions.find((item) => item.slot_key === slotKey);
  if (found !== undefined) {
    return [found];
  }
  return failure("invalid_input", {
    message: `changes[${index}]: ${slotKey} is not in ${day.name}.`,
    fix: `Use one of ${day.prescriptions.map((item) => item.slot_key).join(", ")}, or leave slot_key out for every lift.`,
  });
}

const scope = (day: ProgramDay, items: readonly Prescription[]): string =>
  items.length === 1 && items[0] !== undefined
    ? `${day.name} · ${exerciseName(items[0].exercise_id)}`
    : `${day.name} · all ${plural(items.length, "exercise")}`;

/** The load a slot runs at as planned: its next target, else the load the program writes. */
function plannedLoad(item: Prescription, target: Target): number | null {
  return target.loads.get(item.slot_key) ?? (item.target.kind === "load" ? item.target.load_lb : null);
}

/** The planned load moved by pct and rounded to the gym's plates, in the lifter's unit. */
function scaled(load: number, item: Prescription, by: { pct: number; gymOf: GymOf }): string {
  const loadingType = exerciseById(item.exercise_id)?.loading_type ?? "machine";
  return loadText(snapLoad((load * (100 + by.pct)) / 100, { loadingType, gym: by.gymOf(item.exercise_id) }));
}

/** The gym as each lift meets it, by exercise id. */
type GymOf = (exerciseId: string) => GymInput;

interface Target {
  readonly day: ProgramDay;
  readonly items: readonly Prescription[];
  readonly gymOf: GymOf;
  /** Each slot's planned load in pounds (its next target), by slot key. */
  readonly loads: ReadonlyMap<string, number>;
  /** The adjustment's date, which a moved day starts from. */
  readonly date: string;
}

type OpOf<K extends AdjustOp["op"]> = Extract<AdjustOp, { op: K }>;

/** The one prescription an op touches, or undefined when it touches the whole day. */
const single = (target: Target): Prescription | undefined => (target.items.length === 1 ? target.items[0] : undefined);

function base(target: Target) {
  return { where: scope(target.day, target.items), slot_key: single(target)?.slot_key ?? null };
}

function changeSets(op: OpOf<"change_sets">, target: Target): Item {
  const after = target.items.reduce((n, item) => n + Math.max(1, item.sets + op.delta), 0);
  return { kind: "sets", ...base(target), from: plural(totalSets(target.items), "set"), to: plural(after, "set") };
}

/**
 * One line per lift with a planned load, naming the load to put on the bar
 * ("Back Squat 125 kg → 112.5 kg"), so the AI can say it. A day with no
 * planned loads yet reads as which way they go.
 */
function scaleLoad(op: OpOf<"scale_load">, target: Target): Item[] {
  const lines = target.items.flatMap((item) => {
    const load = plannedLoad(item, target);
    if (load === null) {
      return [];
    }
    const where = `${target.day.name} · ${exerciseName(item.exercise_id)}`;
    const to = scaled(load, item, { pct: op.pct, gymOf: target.gymOf });
    return [{ kind: "load" as const, where, slot_key: item.slot_key, from: loadText(load), to }];
  });
  if (lines.length > 0) {
    return lines;
  }
  return [{ kind: "load", ...base(target), from: "Planned weights", to: op.pct > 0 ? "Heavier" : "Lighter" }];
}

function setLoad(op: OpOf<"set_load">, target: Target): Item {
  const first = target.items[0];
  const load = first === undefined ? null : plannedLoad(first, target);
  const from = load === null ? "Planned" : loadText(load);
  return { kind: "load", ...base(target), from, to: loadText(op.load_lb) };
}

function swap(op: OpOf<"swap_exercise">, target: Target): Item | Failure {
  if (exerciseById(op.exercise_id) === undefined) {
    return unknownExercise(op.exercise_id);
  }
  const from = exerciseName(target.items[0]?.exercise_id ?? "");
  return { kind: "swapped", ...base(target), from, to: exerciseName(op.exercise_id) };
}

function itemFor(op: Exclude<AdjustOp, { op: "add_from_day" }>, target: Target): Item | Item[] | Failure {
  switch (op.op) {
    case "change_sets": {
      return changeSets(op, target);
    }
    case "scale_load": {
      return scaleLoad(op, target);
    }
    case "set_load": {
      return setLoad(op, target);
    }
    case "swap_exercise": {
      return swap(op, target);
    }
    case "skip_exercise": {
      return { kind: "skipped", ...base(target), from: exerciseName(target.items[0]?.exercise_id ?? ""), to: null };
    }
    case "skip_day": {
      return {
        kind: "skipped",
        where: `${target.day.name} · rest day`,
        slot_key: null,
        from: target.day.name,
        to: null,
      };
    }
    case "move_day": {
      const where = `${target.day.name} · moved`;
      return { kind: "day_updated", where, slot_key: null, from: shortDate(target.date), to: shortDate(op.to) };
    }
  }
}

/**
 * The ops with every set_load rounded to what the gym can load, so a load an AI
 * worked out in either unit lands on the lifter's plates.
 */
export function snappedOps(day: ProgramDay, ops: readonly AdjustOp[], gymOf: GymOf): AdjustOp[] {
  return ops.map((op) => {
    if (op.op !== "set_load") {
      return op;
    }
    const slot = day.prescriptions.find((item) => item.slot_key === op.slot_key);
    const id = slot?.exercise_id ?? "";
    const loadingType = exerciseById(id)?.loading_type ?? "machine";
    return { ...op, load_lb: snapLoad(op.load_lb, { loadingType, gym: gymOf(id) }) };
  });
}

/** The diff items for an adjustment, or the first op that names a slot the day lacks. */
export function adjustmentItems(
  day: ProgramDay,
  ops: readonly AdjustOp[],
  plan: { gymOf: GymOf; date: string; loads: ReadonlyMap<string, number>; days: readonly ProgramDay[] },
): Item[] | Failure {
  const problem = wholeDayProblem(ops);
  if (problem !== null) {
    return problem;
  }
  const items: Item[] = [];
  for (const [index, op] of ops.entries()) {
    if (op.op === "add_from_day") {
      const added = addFromDay(op, day, plan.days);
      if ("error" in added) {
        return added;
      }
      items.push(added);
      continue;
    }
    const slots = slotsFor(day, "slot_key" in op ? op.slot_key : undefined, index);
    if (!Array.isArray(slots)) {
      return slots;
    }
    const item = itemFor(op, { day, items: slots, ...plan });
    if (!Array.isArray(item) && "error" in item) {
      return item;
    }
    items.push(...[item].flat());
  }
  return items;
}
