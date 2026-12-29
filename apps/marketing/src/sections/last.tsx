import type { ReactNode } from "react";
import { EmailForm } from "../parts/emailForm.tsx";
import styles from "./last.module.css";

interface LastProps {
  readonly title: string;
  /** A phone, set to the size of the space by `last.module.css`. */
  readonly children: ReactNode;
}

/** The end of every page: what Topset does for them, and the email box. */
export function Last({ title, children }: LastProps) {
  return (
    <section className={styles.last} id="join">
      <h2 className={styles.title}>{title}</h2>
      <EmailForm onBlue />
      <div className={styles.scene}>{children}</div>
    </section>
  );
}
