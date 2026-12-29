"use client";

import { useEffect, useState } from "react";
import { SetCard } from "./setCard.tsx";
import styles from "./tapSet.module.css";

const SETS = 4;
const REST = 90;

const clock = (seconds: number): string => `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`;

/** The set the lifter is on, ready to tap as in the app: the check logs it, the next one takes its place and rest starts. */
export function TapSet({ className }: { readonly className?: string | undefined }) {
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
    <SetCard
      className={className}
      name={`Set ${(done % SETS) + 1} of ${SETS}`}
      target="6–8, RPE 8"
      load="190"
      reps="6"
      onLog={() => {
        setDone(done + 1);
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
        <p className={styles.add}>
          Add to each side
          <span className={styles.green}>25</span>
          <span className={styles.white}>2.5</span>
        </p>
      )}
    </SetCard>
  );
}
