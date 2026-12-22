// Assisted lifts, where the load is the machine's help: the wording as the
// help comes off, and the step after it is all gone.
import { result } from "./judged.ts";
import type { Judged } from "./judged.ts";
import type { NextTargetResult } from "./types.ts";
import { clip, loadText } from "./voice.ts";

/** "Assist down to 45.", or "No assist next time." once the assist is all gone. */
export function assistDown(up: number): string {
  return up <= 0 ? "No assist next time." : `Assist down to ${loadText(up)}.`;
}

/**
 * An assisted lift done with no help at the top of the range: nothing is left
 * to take off, so the next step is the lift on its own.
 */
export function onTopWithoutHelp(judged: Judged): NextTargetResult {
  const because = clip(`Hit ${judged.hit} with no help. Try the bodyweight version next time.`);
  return result(judged, { load_lb: 0, decision: "hold", because });
}
