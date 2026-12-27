// A write from a lifter who signed in but whose profile hasn't arrived. Every
// row belongs to a profile, so the database refuses it until there is one.

/** The database's code for a row naming a record that doesn't exist. */
const FOREIGN_KEY = "23503";
/** The database's name for a table's link from a row to the lifter who owns it. */
const OWNER_LINK = "_athlete_id_athletes_id_fk";

/** Whether the database refused a write because the lifter has no profile yet, from whichever error in the chain says so. */
export function isMissingProfile(error: Error): boolean {
  if ("code" in error && error.code === FOREIGN_KEY) {
    return "constraint_name" in error && String(error.constraint_name).endsWith(OWNER_LINK);
  }
  return error.cause instanceof Error && isMissingProfile(error.cause);
}
