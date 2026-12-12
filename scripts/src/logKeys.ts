// What a log attribute may be called, in the API's logger and the app's
// Diagnostics.note alike (RFC 0015, part 4). Keys are snake_case and name the
// shape of what happened (counts, durations, statuses, code-defined names),
// never a value that identifies the lifter or describes their training. A
// plural key is a count: "exercises": 4 is allowed, "exercise" is not.

/** Words that name the lifter, a record or a training figure. Any of them as a segment of a key fails. */
export const PII_WORDS: ReadonlySet<string> = new Set([
  // Who the lifter is, and how they sign in.
  "athlete",
  "lifter",
  "user",
  "email",
  "name",
  "token",
  "jwt",
  "password",
  "secret",
  "key",
  "ip",
  "cookie",
  "authorization",
  "header",
  "headers",
  // Records, and what carries their ids.
  "id",
  "ids",
  "uuid",
  "path",
  "url",
  "query",
  "body",
  // What the lifter typed.
  "title",
  "text",
  "note",
  "exercise",
  "program",
  // How strong they are, and their health.
  "load",
  "loads",
  "weight",
  "weights",
  "bodyweight",
  "lb",
  "lbs",
  "rep",
  "reps",
  "rpe",
  "e1rm",
  "best",
  "pr",
  "volume",
  "tonnage",
  "hrv",
  "heart",
  "sleep",
  "readiness",
]);

const SNAKE_CASE = /^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$/u;

/** Why `key` may not name a log attribute, or null when it may. */
export function logKeyProblem(key: string): string | null {
  if (!SNAKE_CASE.test(key)) {
    return `Log attribute "${key}" must be snake_case, with any unit in the key (rest_seconds, ms).`;
  }
  const word = key.split("_").find((segment) => PII_WORDS.has(segment));
  if (word !== undefined) {
    return `Log attribute "${key}" names "${word}", which identifies the lifter or their training. Log the shape instead: a count, a duration, a status or a code-defined name.`;
  }
  return null;
}
