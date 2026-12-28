// The two accounts that sign in with a password. Every lifter signs in with an
// emailed code or with Apple, and a password on any other account is refused
// (supabaseTokens.ts).

/**
 * The account Claude's and ChatGPT's directory reviewers use, since their
 * rules forbid email codes. The demo seed gives it a running program with a
 * stalled lift and sets its password from REVIEW_PASSWORD.
 */
export const REVIEW_EMAIL = "review@gettopset.app";

/** The empty account the production probe signs in as (scripts/probe.ts), with PROBE_PASSWORD. */
const PROBE_EMAIL = "probe@gettopset.app";

/** Whether an account may sign in with a password. */
export const hasPassword = (email: string | undefined): boolean => email === REVIEW_EMAIL || email === PROBE_EMAIL;
