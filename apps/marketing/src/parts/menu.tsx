"use client";

import { useId } from "react";
import type { ReactNode } from "react";
import styles from "./menu.module.css";

/** The site's links on a phone, behind one button. Tapping a link, or anywhere else, puts them away. */
export function Menu({ children }: { readonly children: ReactNode }) {
  const id = useId();
  return (
    <>
      <button className={styles.open} type="button" popoverTarget={id} aria-label="Menu">
        <svg viewBox="0 0 24 24" aria-hidden="true">
          <path d="M4 8.5h16M4 15.5h16" />
        </svg>
      </button>
      <div
        className={styles.menu}
        id={id}
        popover="auto"
        onClickCapture={(event) => {
          event.currentTarget.hidePopover();
        }}
      >
        {children}
      </div>
    </>
  );
}
