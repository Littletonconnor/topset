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

const percent = (pct: number): string => `${pct > 0 ? "+" : "−"}${Math.abs(pct)}%`;

function loadLine(item: Prescription, pct: number, gym: GymInput): string {
  if (item.target.kind !== "load") {
    return percent(pct);
  }
  const loadingType = exerciseById(item.exercise_id)?.loading_type ?? "machine";
  return loadText(snapLoad((item.target.load_lb * (100 + pct)) / 100, { loadingType, gym }));
}

interface Target {
  readonly day: ProgramDay;
  readonly items: readonly Prescription[];
  readonly gym: GymInput;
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

function scaleLoad(op: OpOf<"scale_load">, target: Target): Item {
  const one = single(target);
  const from = one?.target.kind === "load" ? loadText(one.target.load_lb) : "Planned loads";
  const to = one === undefined ? percent(op.pct) : loadLine(one, op.pct, target.gym);
  return { kind: "load", ...base(target), from, to };
}

function setLoad(op: OpOf<"set_load">, target: Target): Item {
  const first = target.items[0];
  const from = first?.target.kind === "load" ? loadText(first.target.load_lb) : "Planned";
  return { kind: "load", ...base(target), from, to: loadText(op.load_lb) };
}

function swap(op: OpOf<"swap_exercise">, target: Target): Item | Failure {
  if (exerciseById(op.exercise_id) === undefined) {
    return unknownExercise(op.exercise_id);
  }
  const from = exerciseName(target.items[0]?.exercise_id ?? "");
  return { kind: "swapped", ...base(target), from, to: exerciseName(op.exercise_id) };
}

function itemFor(op: AdjustOp, target: Target): Item | Failure {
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

/** skip_day stands alone, and a day moves once. */
function wholeDayProblem(ops: readonly AdjustOp[]): Failure | null {
  if (ops.some((op) => op.op === "skip_day") && ops.length > 1) {
    return failure("invalid_input", {
      message: "skip_day makes it a rest day, so nothing else can change that session.",
      fix: "Send skip_day alone, or leave it out and make the day lighter with scale_load and change_sets.",
    });
  }
  if (ops.filter((op) => op.op === "move_day").length > 1) {
    return failure("invalid_input", { message: "A session moves once.", fix: "Send one move_day." });
  }
  return null;
}

/**
 * The ops with every set_load rounded to what the gym can load, so a load an AI
 * worked out in either unit lands on the lifter's plates.
 */
export function snappedOps(day: ProgramDay, ops: readonly AdjustOp[], gym: GymInput): AdjustOp[] {
  return ops.map((op) => {
    if (op.op !== "set_load") {
      return op;
    }
    const slot = day.prescriptions.find((item) => item.slot_key === op.slot_key);
    const loadingType = exerciseById(slot?.exercise_id ?? "")?.loading_type ?? "machine";
    return { ...op, load_lb: snapLoad(op.load_lb, { loadingType, gym }) };
  });
}

/** The diff items for an adjustment, or the first op that names a slot the day lacks. */
export function adjustmentItems(
  day: ProgramDay,
  ops: readonly AdjustOp[],
  plan: { gym: GymInput; date: string },
): Item[] | Failure {
  const problem = wholeDayProblem(ops);
  if (problem !== null) {
    return problem;
  }
  const items: Item[] = [];
  for (const [index, op] of ops.entries()) {
    const slots = slotsFor(day, "slot_key" in op ? op.slot_key : undefined, index);
    if (!Array.isArray(slots)) {
      return slots;
    }
    const item = itemFor(op, { day, items: slots, gym: plan.gym, date: plan.date });
    if ("error" in item) {
      return item;
    }
    items.push(item);
  }
  return items;
}
