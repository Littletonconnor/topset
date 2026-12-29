"use client";

import { useEffect, useState } from "react";
import { PlateStack } from "./pins.tsx";
import { SetCard } from "./setCard.tsx";
import styles from "./tapSet.module.css";

const SETS = 4;
const REST = 90;

const clock = (seconds: number): string => `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`;

/** One end of the bar up close, its plates pushed against the collar. */
function BarEnd() {
  return (
    <svg className={styles.bar} viewBox="0 0 214 100" aria-hidden>
      <g transform="translate(44 50) rotate(90)">
        <rect x={-8} y={0} width={16} height={60} fill="url(#pinPost)" />
        <rect x={-12} y={-160} width={24} height={160} rx={4} fill="url(#pinPost)" />
        <rect className={styles.shine} x={-8} y={-157} width={4} height={154} rx={2} />
        <PlateStack plates={[45, 25, 2.5]} full={92} from={0} />
        <rect className={styles.collar} x={-22} y={-5} width={44} height={13} rx={4} />
      </g>
    </svg>
  );
}

/** The set the lifter is on, ready to tap as in the app: the check logs it, the next one takes its place and rest starts. */
export function TapSet({ lift, className }: { readonly lift: string; readonly className?: string | undefined }) {
  const [done, setDone] = useState(0);
  const [left, setLeft] = useState(0);

  useEffect(() => {
    if (left === 0) {
      return undefined;
    }
    const tick = setTimeout(() => {
      setLeft(left - 1);
    }, 1000);
    return () => {
      clearTimeout(tick);
    };
  }, [left]);

  return (
    <div className={className}>
      <div className={styles.lift}>
        <h3>{lift}</h3>
        <span className={styles.sets} aria-hidden>
          {Array.from({ length: SETS }, (_, set) => (
            <i key={set} className={set < done ? styles.logged : undefined} />
          ))}
        </span>
      </div>
      <SetCard
        name={`Set ${Math.min(done + 1, SETS)} of ${SETS}`}
        target="6–8, RPE 8"
        load="190"
        reps="6"
        onLog={() => {
          setDone(done === SETS ? 1 : done + 1);
          setLeft(REST);
        }}
      >
        {left > 0 ? (
          <p className={styles.rest}>
            <span className={styles.gone} style={{ width: `${(left / REST) * 100}%` }} />
            <b>{clock(left)}</b>
            Rest
          </p>
        ) : (
          <div className={styles.load}>
            <BarEnd />
            <p>
              {done === 0 ? "Add to each side" : "On each side"}
              <b>{done === 0 ? "25 + 2.5" : "45 + 25 + 2.5"}</b>
            </p>
          </div>
        )}
      </SetCard>
    </div>
  );
}
