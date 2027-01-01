import Link from "next/link";
import type { ReactNode } from "react";
import styles from "./section.module.css";

interface SectionProps {
  readonly title: string;
  /** What the title leaves to say, in one sentence beside it. */
  readonly rest?: string;
  /** Where to read more. */
  readonly more?: { readonly to: "/lifts" | "/programs"; readonly name: string };
  readonly tone?: "white" | "gray" | "night";
  readonly id?: string;
  /** Drawn from edge to edge under the title, such as a row that scrolls sideways. */
  readonly wide?: ReactNode;
  readonly children?: ReactNode;
}

/** One idea of the page: a title, a sentence about it, and what shows it. */
export function Section({ title, rest, more, tone = "white", id, wide, children }: SectionProps) {
  return (
    <section className={`${styles.section} ${styles[tone]}`} id={id}>
      <div className={styles.inner}>
        <div className={styles.head}>
          <h2 className={styles.title}>{title}</h2>
          {rest !== undefined && (
            <p className={styles.rest}>
              {rest}
              {more !== undefined && (
                <>
                  {" "}
                  <Link className={styles.more} href={more.to} prefetch={false}>
                    {more.name}
                  </Link>
                </>
              )}
            </p>
          )}
        </div>
        {children !== undefined && <div className={styles.body}>{children}</div>}
      </div>
      {wide !== undefined && <div className={styles.body}>{wide}</div>}
    </section>
  );
}
