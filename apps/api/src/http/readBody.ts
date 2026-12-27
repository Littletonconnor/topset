// Reads a request's JSON body as a contract shape. When the body isn't that
// shape, the request's log line says which field broke which rule, so a 400 is
// explained by its own line and never by the value that was sent.
import type { Context } from "hono";
import type { z } from "zod";
import { addInvalid, addToEvent } from "../requestEvent.ts";
import { storableText } from "../storableText.ts";

/** The body parsed by `schema`. An unreadable body parses as `missing`: null, or {} where a body is optional. */
export async function readBody<Shape extends z.ZodType>(
  c: Pick<Context, "req">,
  schema: Shape,
  missing: unknown = null,
): Promise<z.ZodSafeParseResult<z.output<Shape>>> {
  let body: unknown = missing;
  try {
    body = storableText(JSON.parse(await c.req.text()));
  } catch {
    addToEvent({ json_unreadable: true });
  }
  const parsed = schema.safeParse(body);
  if (!parsed.success) {
    addInvalid(parsed.error);
  }
  return parsed;
}
