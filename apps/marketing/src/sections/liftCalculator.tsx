"use client";

import type { Range } from "@topset/training/types.ts";
import type { WeightUnit } from "@topset/training/units.ts";
import { useState } from "react";
import { Choice } from "../parts/choice.tsx";
import type { Drawing } from "../parts/drawings.ts";
import { NextFacts } from "../parts/nextFacts.tsx";
import { inOtherUnit, nextWorkout } from "../parts/nextWorkout.ts";
import type { LiftKit, NextWorkout } from "../parts/nextWorkout.ts";
import { NextPicture } from "../parts/nextPicture.tsx";
import { NumberField } from "../parts/numberField.tsx";
import text from "../parts/text.module.css";
import styles from "./liftCalculator.module.css";

interface CalculatorProps {
  readonly kit: LiftKit;
  readonly aims: readonly Range[];
  /** The rep range it opens on. */
  readonly aim: number;
  readonly start: Readonly<Record<WeightUnit, number>>;
  /** The lift itself, for one with no bar to load. */
  readonly scene: Drawing | null;
}

/** What is typed and picked, as it is on the screen. */
interface Typed {
  readonly unit: WeightUnit;
  readonly weight: string;
  readonly reps: readonly string[];
  /** Which rep range, from 0. */
  readonly aim: number;
}

/** The most a weight or a set of reps can be before it's a slip of the finger. */
const MOST = { weight: 2000, reps: 50 };

/** The number typed, or null when it isn't one a lifter could mean. */
function read(typed: string, most: number): number | null {
  const value = Number(typed.trim().replace(",", "."));
  return value > 0 && value <= most ? value : null;
}

const UNITS = [
  { value: "lb", text: "lb" },
  { value: "kg", text: "kg" },
] as const;

/** The answer to what is typed, or null until it makes sense. */
function answer(kit: LiftKit, range: Range, { unit, weight, reps }: Typed): NextWorkout | null {
  const lifted = read(weight, MOST.weight);
  const done = reps.map((count) => read(count, MOST.reps)).filter((count) => count !== null);
  const whole = done.length === reps.length && done.every((count) => Number.isInteger(count));
  return lifted === null || !whole ? null : nextWorkout(kit, { weight: lifted, unit, reps: done, aim: range });
}

/** The same workout in the other unit. A weight nobody has touched stays a round number. */
function changeUnit({ kit, start }: CalculatorProps, typed: Typed, unit: WeightUnit): Typed {
  const lifted = read(typed.weight, MOST.weight);
  if (unit === typed.unit || lifted === null) {
    return { ...typed, unit };
  }
  const weight = lifted === start[typed.unit] ? start[unit] : inOtherUnit(kit, { weight: lifted, unit: typed.unit });
  return { ...typed, unit, weight: String(weight) };
}

interface LastTimeProps {
  readonly typed: Typed;
  readonly change: (changes: Partial<Typed>) => void;
  readonly onUnit: (unit: WeightUnit) => void;
}

/** The weight, and the reps on each set. */
function LastTime({ typed, change, onUnit }: LastTimeProps) {
  return (
    <>
      <div className={styles.row}>
        <h2 className={text.heading}>Last time</h2>
        <Choice name="unit" label="Unit" size="small" options={UNITS} chosen={typed.unit} onChoose={onUnit} />
      </div>
      <div className={styles.fields}>
        <NumberField
          label="Weight"
          value={typed.weight}
          decimal
          onChange={(weight) => {
            change({ weight });
          }}
        />
        {["Set 1", "Set 2", "Set 3"].map((label, set) => (
          <NumberField
            key={label}
            label={label}
            value={typed.reps[set] ?? ""}
            onChange={(count) => {
              change({ reps: typed.reps.map((old, other) => (other === set ? count : old)) });
            }}
          />
        ))}
      </div>
    </>
  );
}

/** Last workout in, next weight out. */
export function LiftCalculator(props: CalculatorProps) {
  const { kit, aims, start, scene } = props;
  const [typed, setTyped] = useState<Typed>(() => {
    const top = String(aims[props.aim]?.max ?? 0);
    return { unit: "lb", weight: String(start.lb), reps: [top, top, top], aim: props.aim };
  });
  const [before, setBefore] = useState<NextWorkout | null>(null);
  const range = aims[typed.aim] ?? { min: 0, max: 0 };
  const next = answer(kit, range, typed);
  // The last facts stay up while a number is being retyped, so nothing below them moves.
  const facts = next ?? before;
  const change = (changes: Partial<Typed>) => {
    setTyped({ ...typed, ...changes });
    setBefore(facts);
  };
  return (
    <div className={styles.calculator}>
      <div className={styles.halves}>
        <form
          className={styles.last}
          onSubmit={(event) => {
            event.preventDefault();
          }}
        >
          <LastTime
            typed={typed}
            change={change}
            onUnit={(unit) => {
              change(changeUnit(props, typed, unit));
            }}
          />
          <p className={styles.label}>Reps you’re aiming for</p>
          <Choice
            name="aim"
            label="Reps you’re aiming for"
            size="full"
            options={aims.map(({ min, max }, value) => ({ value, text: `${min} to ${max}` }))}
            chosen={typed.aim}
            onChoose={(aim) => {
              change({ aim });
            }}
          />
        </form>
        <NextPicture next={next} unit={typed.unit} scene={scene} />
      </div>
      {facts !== null && <NextFacts next={facts} kit={kit} aim={range} />}
    </div>
  );
}
