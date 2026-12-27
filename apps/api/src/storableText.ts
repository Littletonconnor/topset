// Text pasted, imported or typed by a model can carry two things Postgres refuses to store: an invisible NUL, and half
// of an emoji that something cut in the middle. Either one in a note would keep a whole workout from saving, so every
// body the server reads comes through here first.

/** The same value with its text made fit to store: no NUL, and half an emoji as the replacement character. */
export function storableText(value: unknown): unknown {
  if (typeof value === "string") {
    return value.replaceAll("\0", "").replaceAll(/\p{Surrogate}/gu, "\ufffd");
  }
  if (Array.isArray(value)) {
    return value.map(storableText);
  }
  if (typeof value === "object" && value !== null) {
    return Object.fromEntries(Object.entries(value).map(([key, child]) => [key, storableText(child)]));
  }
  return value;
}
