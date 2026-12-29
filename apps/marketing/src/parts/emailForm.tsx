"use client";

import { useId, useState, useTransition } from "react";
import type { SubmitEvent } from "react";
import { joinList } from "./joinList.ts";
import type { JoinResult } from "./joinList.ts";
import button from "./button.module.css";
import styles from "./emailForm.module.css";

const NOTES: Readonly<Record<JoinResult | "idle", string>> = {
  idle: `Coming soon to iPhone. ${"One email, on the day it’s out.".replaceAll(" ", "\u00A0")}`,
  joined: "You’re on the list. You’ll get one email, on the day it’s out.",
  invalid: "Check the address, then try again.",
  busy: "That’s a lot of tries. Wait a minute, then try again.",
  failed: "That didn’t send. Check your connection, then try again.",
};

/** Leaves an email for the day Topset is out. `onBlue` is the one at the end of the page. */
export function EmailForm({ onBlue = false }: { readonly onBlue?: boolean }) {
  const [result, setResult] = useState<JoinResult | "idle">("idle");
  const [sending, startSending] = useTransition();
  const note = useId();

  function send(event: SubmitEvent<HTMLFormElement>) {
    event.preventDefault();
    const email = new FormData(event.currentTarget).get("email");
    startSending(async () => {
      setResult(await joinList(typeof email === "string" ? email : "", globalThis.location.search));
    });
  }

  const failed = result !== "idle" && result !== "joined";
  return (
    <div className={onBlue ? `${styles.join} ${styles.onBlue}` : styles.join}>
      {result !== "joined" && (
        <form className={styles.form} onSubmit={send}>
          <input
            className={styles.input}
            type="email"
            name="email"
            autoComplete="email"
            aria-label="Your email"
            aria-describedby={note}
            aria-invalid={failed}
            placeholder="Your email"
            maxLength={254}
            required
          />
          <button className={button.button} type="submit" disabled={sending}>
            Tell me when it’s out
          </button>
        </form>
      )}
      <output className={result === "joined" ? styles.joined : styles.note} id={note}>
        {NOTES[result]}
      </output>
    </div>
  );
}
