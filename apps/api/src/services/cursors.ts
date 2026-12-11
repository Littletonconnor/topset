// Opaque page cursors: the sort key of the last row returned, so the next page
// starts after it. Encoded so models pass them back rather than build them.
import { z } from "zod";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

const Encoded = z.object({ at: z.iso.datetime(), id: z.string().min(1) });

export interface Position<Id extends string = string> {
  readonly at: string;
  readonly id: Id;
}

export const encodeCursor = (position: Position): string => Buffer.from(JSON.stringify(position)).toString("base64url");

/** The position a cursor names, with its id checked against the row's id schema. */
export function decodeCursor<S extends z.ZodType<string>>(
  cursor: string | undefined,
  id: S,
): Position<z.output<S>> | null | Failure {
  if (cursor === undefined) {
    return null;
  }
  try {
    const raw = Encoded.parse(JSON.parse(Buffer.from(cursor, "base64url").toString("utf8")));
    return { at: raw.at, id: id.parse(raw.id) };
  } catch {
    return failure("invalid_input", {
      message: "cursor is not one this server gave out.",
      fix: "Pass next_cursor from the previous page exactly, or leave cursor out.",
    });
  }
}
