// What a phone sends with a link: a picture as far as the server looks, and a
// workout's words.
import { SessionID } from "@topset/schema/ids.ts";
import { WorkoutLinkSpec } from "@topset/schema/sharedLinks.ts";
import { newId } from "../src/services/ids.ts";

/** A JPEG as far as the server looks, different for each `fill`. */
export const jpegOf = (fill: number, size = 1000): string =>
  Buffer.concat([Buffer.from("/9j/", "base64"), Buffer.alloc(size, fill)]).toString("base64");

/** Lower: a squat PR and a leg press. */
export const lowerDay = (fields: Partial<WorkoutLinkSpec> = {}): WorkoutLinkSpec =>
  WorkoutLinkSpec.parse({
    session_id: newId("ses", SessionID),
    kind: "workout",
    name: "Lower",
    detail: "9 sets, 1 PR",
    lines: [
      { name: "Back Squat", figure: "255 lb × 6", best: true },
      { name: "Leg Press", figure: "370 lb × 12", best: false },
    ],
    jpeg_base64: jpegOf(1),
    ...fields,
  });
