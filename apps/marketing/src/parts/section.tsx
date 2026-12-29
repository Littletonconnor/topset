import type { ReactNode } from "react";
import styles from "./section.module.css";

interface SectionProps {
  readonly title: string;
  /** The second sentence of the title, in gray. */
  readonly rest?: string;
  /** The small blue line above the title. */
  readonly topic?: string;
  readonly tone?: "white" | "gray" | "night";
  readonly id?: string;
  /** Drawn from edge to edge under the title, such as a row that scrolls sideways. */
  readonly wide?: ReactNode;
  readonly children?: ReactNode;
}

/** One idea of the page: a topic, a title, and what shows it. */
export function Section({ title, rest, topic, tone = "white", id, wide, children }: SectionProps) {
  return (
    <section className={`${styles.section} ${styles[tone]}`} id={id}>
      <div className={styles.inner}>
        {topic !== undefined && <p className={styles.topic}>{topic}</p>}
        <h2 className={styles.title}>
          {title}
          {rest !== undefined && <span> {rest}</span>}
        </h2>
        {children !== undefined && <div className={styles.body}>{children}</div>}
      </div>
      {wide !== undefined && <div className={styles.body}>{wide}</div>}
    </section>
  );
}
