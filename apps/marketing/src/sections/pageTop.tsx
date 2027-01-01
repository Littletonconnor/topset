import type { ReactNode } from "react";
import { Crumbs } from "../parts/crumbs.tsx";
import type { CrumbsProps } from "../parts/crumbs.tsx";
import text from "../parts/text.module.css";
import styles from "./pageTop.module.css";

interface PageTopProps {
  /** Where the page sits. A page that lists the others has nothing above it. */
  readonly crumbs?: CrumbsProps;
  readonly title: string;
  readonly lead: string;
  readonly children: ReactNode;
}

/** The start of every page but the home page: what someone searched for, then the thing itself. */
export function PageTop({ crumbs, title, lead, children }: PageTopProps) {
  return (
    <div className={styles.top}>
      <div className={styles.words}>
        {crumbs !== undefined && <Crumbs {...crumbs} />}
        <h1 className={styles.title}>{title}</h1>
        <p className={`${text.lead} ${styles.lead}`}>{lead}</p>
      </div>
      {children}
    </div>
  );
}
