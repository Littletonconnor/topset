// Typed ids. Clients make them, so a set logged in a basement has its final id
// at once: a prefix plus a ULID, "ses_01JEB2W9K1C4F8T0V3M6Q7Z2HD". Each id is
// branded, so TypeScript refuses a SessionID where a ProgramID belongs.
import { z } from "zod";

/** Crockford base32, 26 characters: the ULID alphabet. */
const ULID = "[0-9A-HJKMNP-TV-Z]{26}";

function prefixedId<const Brand extends string>(prefix: string, brand: Brand) {
  return z
    .string()
    .regex(new RegExp(`^${prefix}_${ULID}$`), `Expected a ${brand}: ${prefix}_ followed by a ULID`)
    .brand<Brand>();
}

export const AthleteID = prefixedId("ath", "AthleteID");
export const SettingsID = prefixedId("stg", "SettingsID");
export const GymID = prefixedId("gym", "GymID");
export const CustomExerciseID = prefixedId("cx", "CustomExerciseID");
export const ProgramID = prefixedId("prg", "ProgramID");
export const VersionID = prefixedId("ver", "VersionID");
export const SessionID = prefixedId("ses", "SessionID");
export const SessionExerciseID = prefixedId("sex", "SessionExerciseID");
export const SetID = prefixedId("set", "SetID");
export const NoteID = prefixedId("not", "NoteID");
export const ReportID = prefixedId("rpt", "ReportID");
export const MetricID = prefixedId("met", "MetricID");
export const DataSourceID = prefixedId("src", "DataSourceID");
export const ConnectionID = prefixedId("con", "ConnectionID");
export const ProposalID = prefixedId("prp", "ProposalID");
export const ChangeID = prefixedId("chg", "ChangeID");

/** A catalog slug that never changes ("barbell-bench-press"); renames add an alias instead. */
export const SessionOverrideID = prefixedId("ovr", "SessionOverrideID");
export const FeedbackID = prefixedId("fbk", "FeedbackID");
export const InsightID = prefixedId("ins", "InsightID");
export const LifterGoalID = prefixedId("gol", "LifterGoalID");
export const SuppressionID = prefixedId("sup", "SuppressionID");
export const FriendReportID = prefixedId("frp", "FriendReportID");
export const ChallengeID = prefixedId("chl", "ChallengeID");
export const RanWithID = prefixedId("rnw", "RanWithID");
export const NamedPersonID = prefixedId("per", "NamedPersonID");
export const CatalogExerciseID = z
  .string()
  .regex(/^[a-z0-9]+(-[a-z0-9]+)*$/, "Expected a catalog slug such as back-squat")
  .brand<"CatalogExerciseID">();

/** A catalog slug, or cx_ plus a ULID for an exercise the lifter made. */
export const ExerciseID = z.union([CatalogExerciseID, CustomExerciseID], {
  error: "Expected an ExerciseID: a catalog slug such as back-squat, or cx_ followed by a ULID",
});

export type AthleteID = z.infer<typeof AthleteID>;
export type SettingsID = z.infer<typeof SettingsID>;
export type GymID = z.infer<typeof GymID>;
export type CustomExerciseID = z.infer<typeof CustomExerciseID>;
export type ProgramID = z.infer<typeof ProgramID>;
export type VersionID = z.infer<typeof VersionID>;
export type SessionID = z.infer<typeof SessionID>;
export type SessionExerciseID = z.infer<typeof SessionExerciseID>;
export type SetID = z.infer<typeof SetID>;
export type NoteID = z.infer<typeof NoteID>;
export type ReportID = z.infer<typeof ReportID>;
export type MetricID = z.infer<typeof MetricID>;
export type DataSourceID = z.infer<typeof DataSourceID>;
export type ConnectionID = z.infer<typeof ConnectionID>;
export type ProposalID = z.infer<typeof ProposalID>;
export type ChangeID = z.infer<typeof ChangeID>;
export type CatalogExerciseID = z.infer<typeof CatalogExerciseID>;
export type ExerciseID = z.infer<typeof ExerciseID>;
export type SessionOverrideID = z.infer<typeof SessionOverrideID>;
export type FeedbackID = z.infer<typeof FeedbackID>;
export type InsightID = z.infer<typeof InsightID>;
export type LifterGoalID = z.infer<typeof LifterGoalID>;
export type SuppressionID = z.infer<typeof SuppressionID>;
export type FriendReportID = z.infer<typeof FriendReportID>;
export type ChallengeID = z.infer<typeof ChallengeID>;
export type RanWithID = z.infer<typeof RanWithID>;
export type NamedPersonID = z.infer<typeof NamedPersonID>;
