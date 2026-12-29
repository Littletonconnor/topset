"use client";

import { useState } from "react";
import type { ReactNode } from "react";
import { Choice } from "./choice.tsx";
import { standingOf } from "./drawings.ts";
import type { Drawing } from "./drawings.ts";
import { Picture } from "./picture.tsx";
import styles from "./programFinder.module.css";

export interface FoundDay {
  /** "Mon". */
  readonly day: string;
  readonly name: string;
  /** The lift that stands for the day. */
  readonly picture: string;
  readonly lifts: readonly { readonly name: string; readonly sets: string }[];
  readonly more: number;
}

export interface FoundWeek {
  readonly program: string;
  readonly days: readonly FoundDay[];
}

export interface Want {
  readonly name: string;
  readonly picture: Drawing;
  /** The program for this many days a week. */
  readonly weeks: Readonly<Record<number, FoundWeek>>;
}

interface ProgramFinderProps {
  readonly wants: readonly Want[];
  readonly days: readonly number[];
  readonly start: number;
  /** The land the week stands on. */
  readonly land: ReactNode;
}

/** The week for the answers: a lifter on the ground for each day, and what the day holds under them. */
function Week({
  week,
  land,
  children,
}: {
  readonly week: FoundWeek;
  readonly land: ReactNode;
  readonly children: ReactNode;
}) {
  return (
    <div className={styles.week}>
      <div className={styles.scene}>
        {land}
        <div className={styles.words} aria-live="polite">
          <p>Your program</p>
          <h3>{week.program}</h3>
        </div>
        <div className={styles.switch}>{children}</div>
        <ul className={styles.lifters} key={`${week.program} ${week.days.length}`}>
          {week.days.map(({ day, picture }) => (
            <li key={day}>
              <Picture src={standingOf(picture)} alt="" />
              {day}
            </li>
          ))}
        </ul>
      </div>
      <ul className={styles.days}>
        {week.days.map(({ day, name, lifts, more }) => (
          <li key={day}>
            <p className={styles.day}>{day}</p>
            <div>
              <h4>{name}</h4>
              <ul>
                {lifts.map((lift) => (
                  <li key={lift.name}>
                    <span>{lift.name}</span> <b>{lift.sets}</b>
                  </li>
                ))}
              </ul>
              {more > 0 && <p className={styles.rest}>and {more} more</p>}
            </div>
          </li>
        ))}
      </ul>
    </div>
  );
}

/** The app's own questions: what you want, and how many days you have. The week for the answers is under them. */
export function ProgramFinder({ wants, days, start, land }: ProgramFinderProps) {
  const [want, setWant] = useState(0);
  const [count, setCount] = useState(start);
  const week = wants[want]?.weeks[count];
  return (
    <>
      <fieldset className={styles.wants}>
        <legend>What do you want most?</legend>
        {wants.map(({ name, picture }, place) => (
          <label key={name} className={styles.want}>
            <input
              type="radio"
              name="want"
              checked={place === want}
              onChange={() => {
                setWant(place);
              }}
            />
            <Picture src={picture} alt="" />
            <b>{name}</b>
          </label>
        ))}
      </fieldset>
      {week !== undefined && (
        <Week week={week} land={land}>
          <Choice
            name="week"
            label="Days a week"
            options={days.map((value) => ({ value, text: `${value} days` }))}
            chosen={count}
            onChoose={setCount}
            size="full"
          />
        </Week>
      )}
    </>
  );
}
