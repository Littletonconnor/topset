import type { ProgramPage } from "../parts/programPages.ts";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import { WeekPegs } from "../parts/weekPegs.tsx";
import { exampleFor } from "../parts/weeks.ts";
import type { Example } from "../parts/weeks.ts";
import styles from "./addWeight.module.css";

interface Advice {
  readonly title: string;
  readonly rules: readonly { readonly when: string; readonly answer: string }[];
  readonly first: string;
}

function byPercent(top: number): Advice {
  return {
    title: "Heavier for three weeks, then lighter.",
    rules: [
      { when: "Got every rep?", answer: "Add 5 lb to your max after week 4. Every weight goes up with it." },
      { when: "Missed one?", answer: "Keep the same max and run the four weeks again." },
      {
        when: "The lighter week?",
        answer: `Do it even if you feel good. It’s what gets you ready to go past ${top}%.`,
      },
    ],
    first: "Work out your max from a hard set of 3 to 5, then take 5% off it. Starting light leaves room to climb.",
  };
}

function byReps({ lift }: Example, harder: string | undefined): Advice {
  const { min, max } = lift.reps;
  const between = max - min === 2 ? `${min} or ${max - 1} reps?` : `Somewhere from ${min} to ${max - 1}?`;
  const lighter = "Try the same weight again. If that keeps happening, go a little lighter.";
  return {
    title: harder === undefined ? "Add reps first, then weight." : "Add reps first, then make it harder.",
    rules: [
      { when: `${max} reps on every set?`, answer: harder ?? `Add 5 lb next time and start again from ${min}.` },
      { when: between, answer: `Keep ${harder === undefined ? "the weight" : "it the same"} and get one more rep.` },
      {
        when: `Fewer than ${min}?`,
        answer: harder === undefined ? lighter : "Pick an easier version until you get there.",
      },
    ],
    first: "Stop each set with about three reps left, and write down what you get.",
  };
}

/** How the weight goes up from week to week. */
export function AddWeight({ page }: { readonly page: ProgramPage }) {
  const example = exampleFor(page);
  const { percent } = example.lift;
  const { title, rules, first } = percent === undefined ? byReps(example, page.harder) : byPercent(percent);
  const weeks = example.weeks.map(({ top, under }, place) => `week ${place + 1}, ${top}, ${under}`).join("; ");
  return (
    <Section
      topic={page.harder === undefined ? "When to add weight" : "When to make it harder"}
      title={title}
      rest={`Here’s your ${example.name}.`}
    >
      <WeekPegs weeks={example.weeks} label={`Four weeks of the ${example.name}: ${weeks}`} />
      <div className={styles.rules}>
        {rules.map(({ when, answer }) => (
          <div key={when}>
            <h3 className={text.heading}>{when}</h3>
            <p className={text.soft}>{answer}</p>
          </div>
        ))}
      </div>
      <p className={`${text.soft} ${styles.first}`}>
        <b>First week?</b> {first}
      </p>
    </Section>
  );
}
