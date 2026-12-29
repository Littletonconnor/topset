"use client";

import type { Range } from "@topset/training/types.ts";
import type { WeightUnit } from "@topset/training/units.ts";
import { useState } from "react";
import { Choice } from "../parts/choice.tsx";
import type { Drawing } from "../parts/drawings.ts";
import { LoadedBar } from "../parts/loadedBar.tsx";
import { NextFacts } from "../parts/nextFacts.tsx";
import { inOtherUnit, nextWorkout } from "../parts/nextWorkout.ts";
import type { LiftKit } from "../parts/nextWorkout.ts";
import { Picture } from "../parts/picture.tsx";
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

interface FieldProps {
  readonly label: string;
  readonly value: string;
  readonly decimal?: boolean;
  readonly onChange: (value: string) => void;
}

function Field({ label, value, decimal = false, onChange }: FieldProps) {
  return (
    <label className={`${styles.field} ${decimal ? styles.whole : ""}`}>
      <span>{label}</span>
      <input
        value={value}
        inputMode={decimal ? "decimal" : "numeric"}
        maxLength={decimal ? 6 : 2}
        autoComplete="off"
        onFocus={(event) => event.target.select()}
        onChange={(event) => onChange(event.target.value)}
      />
    </label>
  );
}

/** The most a weight or a set of reps can be before it's a slip of the finger. */
const MOST = { weight: 2000, reps: 50 };

/** The number typed, or null when it isn't one a lifter could mean. */
function read(typed: string, most: number): number | null {
  const value = Number(typed.trim().replace(",", "."));
  return typed.trim() !== "" && value > 0 && value <= most ? value : null;
}

const UNITS = [
  { value: "lb", text: "lb" },
  { value: "kg", text: "kg" },
] as const;

/** Last workout in, next weight out. */
export function LiftCalculator({ kit, aims, aim, start, scene }: CalculatorProps) {
  const [unit, setUnit] = useState<WeightUnit>("lb");
  const [weight, setWeight] = useState(String(start.lb));
  const [picked, setPicked] = useState(aim);
  const range = aims[picked] ?? { min: 6, max: 8 };
  const [reps, setReps] = useState(() => [range.max, range.max, range.max].map(String));
  const lifted = read(weight, MOST.weight);
  const done = reps.map((typed) => read(typed, MOST.reps)).filter((count) => count !== null && Number.isInteger(count));
  const next =
    lifted === null || done.length < reps.length
      ? null
      : nextWorkout(kit, { weight: lifted, unit, reps: done.map(Number), aim: range });

  const changeUnit = (chosen: WeightUnit) => {
    // Untouched, it opens on a round number in either unit.
    const untouched = weight === String(start[unit]);
    if (chosen !== unit && lifted !== null) {
      setWeight(String(untouched ? start[chosen] : inOtherUnit(kit, { weight: lifted, unit })));
    }
    setUnit(chosen);
  };

  return (
    <div className={styles.calculator}>
      <div className={styles.halves}>
        <form className={styles.last} onSubmit={(event) => event.preventDefault()}>
          <div className={styles.row}>
            <h2 className={text.heading}>Last time</h2>
            <Choice name="unit" label="Unit" size="small" options={UNITS} chosen={unit} onChoose={changeUnit} />
          </div>
          <div className={styles.fields}>
            <Field label="Weight" value={weight} decimal onChange={setWeight} />
            {["Set 1", "Set 2", "Set 3"].map((label, set) => (
              <Field
                key={label}
                label={label}
                value={reps[set] ?? ""}
                onChange={(value) => setReps(reps.map((old, other) => (other === set ? value : old)))}
              />
            ))}
          </div>
          <p className={styles.label}>Reps you’re aiming for</p>
          <Choice
            name="aim"
            label="Reps you’re aiming for"
            size="full"
            options={aims.map(({ min, max }, value) => ({ value, text: `${min} to ${max}` }))}
            chosen={picked}
            onChoose={setPicked}
          />
        </form>
        <div className={styles.next}>
          <div className={styles.picture}>
            {scene === null ? (
              <LoadedBar plates={next?.plates ?? []} unit={unit} className={styles.bar} />
            ) : (
              <Picture src={scene} alt="" className={styles.scene} first />
            )}
            <output className={styles.answer}>
              <span className={text.heading}>Next time</span>
              {next !== null && (
                <span className={styles.weight}>
                  {next.weight}
                  <small> {unit}</small>
                </span>
              )}
            </output>
          </div>
          <p className={styles.why}>{next?.why ?? "Put in the weight, and the reps you got on each set."}</p>
        </div>
      </div>
      <NextFacts next={next} kit={kit} aim={range} />
    </div>
  );
}
