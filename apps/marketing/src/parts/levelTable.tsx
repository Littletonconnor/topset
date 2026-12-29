"use client";

import { useState } from "react";
import { Choice } from "./choice.tsx";
import styles from "./levelTable.module.css";

export interface LevelRows {
  /** Body weights across the top. */
  readonly weights: readonly number[];
  readonly rows: readonly { readonly level: string; readonly maxes: readonly number[] }[];
}

const WHO = [
  { value: "men", text: "Men" },
  { value: "women", text: "Women" },
] as const;

/** The most a lifter could lift once at each level, by body weight. */
export function LevelTable({ men, women }: { readonly men: LevelRows; readonly women: LevelRows }) {
  const [who, setWho] = useState<"men" | "women">("men");
  return (
    <>
      <Choice name="who" label="Men or women" options={WHO} chosen={who} onChoose={setWho} />
      {[
        { key: "men", ...men },
        { key: "women", ...women },
      ].map(({ key, weights, rows }) => (
        <div key={key} className={styles.card} hidden={key !== who}>
          <table className={styles.table}>
            <thead>
              <tr>
                <th scope="col">You weigh</th>
                {weights.map((weight) => (
                  <th key={weight} scope="col">
                    {weight}
                    <span> lb</span>
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {rows.map(({ level, maxes }) => (
                <tr key={level}>
                  <th scope="row">{level}</th>
                  {maxes.map((max, place) => (
                    <td key={weights[place]}>{max}</td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ))}
    </>
  );
}
