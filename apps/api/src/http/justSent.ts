// A link leaves the phone the moment it is made, and Messages opens it at once
// to draw its preview, sometimes before the phone's upload has landed. A page
// that isn't there yet is looked for again for a moment, because Messages asks
// only once.
import { setTimeout as pause } from "node:timers/promises";

/** Looked for this many times more, this far apart: about two seconds in all. */
const TRIES = 5;
const APART_MS = 400;

/** What `read` finds, once it is `ready` or the wait is over. */
export async function justSent<Found>(
  read: () => Promise<Found>,
  ready: (found: Found) => boolean,
  tries = TRIES,
): Promise<Found> {
  const found = await read();
  if (tries === 0 || ready(found)) {
    return found;
  }
  await pause(APART_MS);
  return justSent(read, ready, tries - 1);
}
