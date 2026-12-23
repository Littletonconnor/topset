// Takes the lifter's data out of an error's text before it is written
// anywhere: stdout, the local log file or crash reporting. Errors quote what
// they choked on, so a failed query lists its values and a JSON error repeats
// the body it could not read.

/** Drizzle's query errors end with the query's bound values: loads, reps, ids. A stack may follow them. */
const QUERY_PARAMS = /\s*params:[\s\S]*?(?=\n\s+at |$)/u;
/** JSON.parse quotes the text it was given. */
const JSON_TEXT = /Unexpected [^\n]*(?= is not valid JSON)/gu;
/** Postgres quotes the value a column refused: `invalid input syntax for type integer: "abc"`. */
const REFUSED_VALUE = /: "(?:[^"\\\n]|\\.)*"/gu;
const EMAIL = /[\w.+-]+@[\w-]+\.[\w.-]+/gu;
const UUID = /\b[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\b/giu;
/** Topset's own ids: a short prefix and a ULID. */
const RECORD_ID = /\b[a-z]{2,5}_[0-9A-Z]{26}\b/gu;
/** Signed tokens and Supabase keys. */
const TOKEN = /\beyJ[\w-]+\.[\w-]+\.[\w-]+|\bsb_(?:secret|publishable)_[\w-]+/gu;

/** An error's message or stack without anything that names the lifter or quotes their data. */
export function scrubText(text: string): string {
  return text
    .replace(QUERY_PARAMS, " params: [dropped]")
    .replaceAll(JSON_TEXT, "[dropped]")
    .replaceAll(REFUSED_VALUE, ': "[dropped]"')
    .replaceAll(TOKEN, "[token]")
    .replaceAll(EMAIL, "[email]")
    .replaceAll(UUID, "[uuid]")
    .replaceAll(RECORD_ID, "[id]");
}
