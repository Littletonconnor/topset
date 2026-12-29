"use client";

import { createContext, useContext, useMemo, useState } from "react";
import type { ReactNode } from "react";
import { Choice } from "./choice.tsx";

interface Week {
  readonly days: number;
  readonly choose: (days: number) => void;
}

const WeekContext = createContext<Week>({ days: 0, choose: () => undefined });

/** Holds how many days a week the visitor is looking at, for every part of the page that follows it. */
export function WeekChoice({ start, children }: { readonly start: number; readonly children: ReactNode }) {
  const [days, setDays] = useState(start);
  const week = useMemo(() => ({ days, choose: setDays }), [days]);
  return <WeekContext value={week}>{children}</WeekContext>;
}

/** The switch: "2 days", "3 days", "4 days". */
export function WeekSwitch({ options }: { readonly options: readonly number[] }) {
  const { days, choose } = useContext(WeekContext);
  return (
    <Choice
      name="days"
      label="Days a week"
      options={options.map((count) => ({ value: count, text: `${count} days` }))}
      chosen={days}
      onChoose={choose}
    />
  );
}

/** Shows what is in it only for these numbers of days. All of it is in the page, so a search engine reads every version. */
export function ForDays({ days, children }: { readonly days: readonly number[]; readonly children: ReactNode }) {
  const week = useContext(WeekContext);
  return <div hidden={!days.includes(week.days)}>{children}</div>;
}
