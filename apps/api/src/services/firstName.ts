// A lifter's name as someone who isn't their friend sees it: the first one,
// on a link's page, in Messages' preview and before asking to be friends.
// Find people adds the last initial, to tell two Sams apart.

/** "sam Lee" to "Sam". */
export function firstName(name: string): string {
  const [first = ""] = name.trim().split(/\s+/);
  return first.charAt(0).toUpperCase() + first.slice(1);
}

/** "sam lee" to "Sam L.", and "Sam" to "Sam": how a lifter is listed for everyone. */
export function shortName(name: string): string {
  const words = name.trim().split(/\s+/);
  const last = words.length > 1 ? (words.at(-1) ?? "") : "";
  const initial = /^\p{L}/u.exec(last)?.[0];
  return initial === undefined ? firstName(name) : `${firstName(name)} ${initial.toUpperCase()}.`;
}
