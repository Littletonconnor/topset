import type { ReactNode } from "react";
import text from "../parts/text.module.css";
import { TopBar } from "./topBar.tsx";
import styles from "./pageTop.module.css";

interface PageTopProps {
  /** The small blue line above the heading. */
  readonly topic: string;
  readonly title: string;
  readonly lead: string;
  readonly children: ReactNode;
}

/** The start of a program's page or a lift's: what someone searched for, then the thing itself. */
export function PageTop({ topic, title, lead, children }: PageTopProps) {
  return (
    <div className={styles.top}>
      <TopBar away />
      <div className={styles.words}>
        <p className={styles.topic}>{topic}</p>
        <h1 className={styles.title}>{title}</h1>
        <p className={`${text.lead} ${styles.lead}`}>{lead}</p>
      </div>
      {children}
    </div>
  );
}
