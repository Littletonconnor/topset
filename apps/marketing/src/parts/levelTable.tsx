"use client";

import { useState } from "react";
import { Choice } from "./choice.tsx";
import styles from "./levelTable.module.css";

export interface LevelRows {
  /** What the first column says over the levels. */
  readonly corner: string;
  /** What is across the top: body weights, or lifts at one body weight. */
  readonly columns: readonly (string | number)[];
  readonly rows: readonly { readonly level: string; readonly maxes: readonly number[] }[];
}

interface LevelTableProps {
  readonly men: LevelRows;
  readonly women: LevelRows;
  /** On white, where a white card would only push the table in from the edge. */
  readonly flush?: boolean;
}

const WHO = [
  { value: "men", text: "Men" },
  { value: "women", text: "Women" },
] as const;

/** The most a lifter could lift once at each level. */
export function LevelTable({ men, women, flush = false }: LevelTableProps) {
  const [who, setWho] = useState<"men" | "women">("men");
  return (
    <>
      <Choice name="who" label="Men or women" options={WHO} chosen={who} onChoose={setWho} />
      {[
        { key: "men", ...men },
        { key: "women", ...women },
      ].map(({ key, corner, columns, rows }) => (
        <div key={key} className={flush ? `${styles.card} ${styles.flush}` : styles.card} hidden={key !== who}>
          <table className={styles.table}>
            <thead>
              <tr>
                <th scope="col">{corner}</th>
                {columns.map((column) => (
                  <th key={column} scope="col">
                    {column}
                    {typeof column === "number" && <span> lb</span>}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {rows.map(({ level, maxes }) => (
                <tr key={level}>
                  <th scope="row">{level}</th>
                  {maxes.map((max, place) => (
                    <td key={columns[place]}>{max}</td>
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
