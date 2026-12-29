// A lifter's name as someone who isn't their friend sees it: the first one,
// on a link's page, in Messages' preview and before asking to be friends.

/** "sam Lee" to "Sam". */
export function firstName(name: string): string {
  const [first = ""] = name.trim().split(/\s+/);
  return first.charAt(0).toUpperCase() + first.slice(1);
}
