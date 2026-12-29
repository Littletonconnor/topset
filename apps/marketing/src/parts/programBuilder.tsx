"use client";

import { useState } from "react";
import land from "../pictures/buildLand.webp";
import landNarrow from "../pictures/buildLandNarrow.webp";
import { drawingOf } from "./drawings.ts";
import { Picture } from "./picture.tsx";
import styles from "./programBuilder.module.css";
import { Scene } from "./scene.tsx";

const MUSCLES = [
  { name: "Chest", others: 6, aim: 10 },
  { name: "Back", others: 8, aim: 10 },
  { name: "Side delts", others: 3, aim: 8 },
] as const;

type Muscle = (typeof MUSCLES)[number]["name"];

/** Monday, as the app fills it in. The rest of the week's sets are in `others`. */
const LIFTS: readonly { id: string; name: string; reps: string; muscle: Muscle; sets: number }[] = [
  { id: "barbell-bench-press", name: "Barbell Bench Press", reps: "6–10 reps", muscle: "Chest", sets: 4 },
  { id: "chest-supported-dumbbell-row", name: "Chest-Supported Row", reps: "8–12 reps", muscle: "Back", sets: 3 },
  { id: "pec-deck", name: "Pec Deck", reps: "10–15 reps", muscle: "Chest", sets: 2 },
  { id: "lat-pulldown", name: "Lat Pulldown", reps: "8–12 reps", muscle: "Back", sets: 3 },
  { id: "cable-lateral-raise", name: "Cable Lateral Raise", reps: "12–20 reps", muscle: "Side delts", sets: 3 },
];
const MOST = 5;

const PLATE = { width: 128, height: 15, gap: 1 } as const;
const VIEW = { width: 480, height: 340, ground: 332, first: 80, step: 160, post: 318 } as const;

/** A pin with a plate for each set a muscle gets in a week, gold for the ones just added. */
function MusclePin({ place, sets, start }: { readonly place: number; readonly sets: number; readonly start: number }) {
  return (
    <g transform={`translate(${VIEW.first + VIEW.step * place} ${VIEW.ground})`}>
      <ellipse className={styles.shadow} cy={2} rx={PLATE.width * 0.6} ry={6} />
      <rect x={-4} y={-VIEW.post} width={8} height={VIEW.post} rx={4} fill="url(#pinPost)" />
      {Array.from({ length: sets }, (_, plate) => {
        const shape = {
          x: PLATE.width / -2,
          y: -(plate + 1) * (PLATE.height + PLATE.gap) - 3,
          width: PLATE.width,
          height: PLATE.height,
          rx: 5,
        };
        return (
          <g key={plate} className={plate < start ? styles.plate : `${styles.plate} ${styles.added}`}>
            <rect {...shape} />
            <rect {...shape} fill="url(#pinRound)" />
            <rect {...shape} fill="url(#pinTop)" />
          </g>
        );
      })}
    </g>
  );
}

interface StepperProps {
  readonly name: string;
  readonly sets: number;
  readonly onChange: (sets: number) => void;
}

/** One set fewer, how many there are, one more. */
function Stepper({ name, sets, onChange }: StepperProps) {
  const step = (by: number, label: string, path: string) => (
    <button
      type="button"
      aria-label={`${label} ${name}`}
      disabled={sets + by < 1 || sets + by > MOST}
      onClick={() => {
        onChange(sets + by);
      }}
    >
      <svg viewBox="0 0 20 20" aria-hidden>
        <path d={path} />
      </svg>
    </button>
  );
  return (
    <div className={styles.stepper}>
      {step(-1, "One set fewer of", "M4 10h12")}
      <output aria-label={`Sets of ${name}`}>{sets}</output>
      {step(1, "One more set of", "M4 10h12M10 4v12")}
    </div>
  );
}

/** A day of a program being built: change a lift's sets, and see what each muscle gets in a week. */
export function ProgramBuilder() {
  const [sets, setSets] = useState(LIFTS.map((lift) => lift.sets));
  const weekly = MUSCLES.map(({ name, others, aim }) => {
    const inDay = (counts: readonly number[]) =>
      LIFTS.reduce((sum: number, lift, place) => sum + (lift.muscle === name ? (counts[place] ?? 0) : 0), others);
    return { name, aim, now: inDay(sets), start: inDay(LIFTS.map((lift) => lift.sets)) };
  });
  return (
    <Scene wide={land} narrow={landNarrow} className={styles.scene}>
      <div className={styles.card}>
        <p className={styles.top}>
          <b>Upper A</b> <span>Monday</span>
        </p>
        <ul>
          {LIFTS.map(({ id, name, reps }, place) => (
            <li key={id}>
              <Picture src={drawingOf(id)} alt="" />
              <p>
                <b>{name}</b>
                <span>{reps}</span>
              </p>
              <Stepper
                name={name}
                sets={sets[place] ?? 1}
                onChange={(count) => {
                  setSets(sets.map((now, index) => (index === place ? count : now)));
                }}
              />
            </li>
          ))}
        </ul>
      </div>
      <div className={styles.muscles}>
        <h3>Sets a week</h3>
        <svg viewBox={`0 0 ${VIEW.width} ${VIEW.height}`} aria-hidden>
          {weekly.map(({ name, now, start }, place) => (
            <MusclePin key={name} place={place} sets={now} start={start} />
          ))}
        </svg>
        <dl aria-live="polite">
          {weekly.map(({ name, now, aim }) => (
            <div key={name}>
              <dt>{name}</dt>
              <dd>
                <b>{now}</b>
                <span className={now < aim ? styles.short : undefined}>
                  {now < aim ? `Aim for ${aim}` : "On target"}
                </span>
              </dd>
            </div>
          ))}
        </dl>
      </div>
    </Scene>
  );
}
