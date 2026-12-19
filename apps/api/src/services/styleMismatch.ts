// Set-style settings that a prescription's scheme doesn't read, which
// validate_program refuses so a program does what it says.
import type { Prescription } from "@topset/schema/program.ts";

interface StyleHit {
  readonly code: "style_mismatch";
  readonly field: "mini_sets" | "pause_s" | "drop_pct";
  readonly message: string;
}

/** The set-style settings each scheme reads; any other is a mistake, not a no-op. */
const STYLE_READS: Record<Prescription["scheme"], readonly ("mini_sets" | "pause_s" | "drop_pct")[]> = {
  straight: [],
  top_backoff: [],
  rest_pause: ["mini_sets", "pause_s"],
  myo_reps: ["mini_sets", "pause_s"],
  drop: ["mini_sets", "drop_pct"],
};

/** A style setting the scheme ignores, or more than 3 mini sets or drops outside myo-reps. */
export function styleMismatch(item: Prescription): StyleHit | null {
  const unread = (["mini_sets", "pause_s", "drop_pct"] as const).find(
    (field) => item[field] !== null && !STYLE_READS[item.scheme].includes(field),
  );
  if (unread !== undefined) {
    return {
      code: "style_mismatch",
      field: unread,
      message: `A ${item.scheme} slot doesn't use ${unread}; leave it null.`,
    };
  }
  return item.scheme !== "myo_reps" && item.mini_sets !== null && item.mini_sets > 3
    ? {
        code: "style_mismatch",
        field: "mini_sets",
        message: `${item.scheme} takes 1 to 3 mini_sets; only myo_reps goes to 5.`,
      }
    : null;
}
