// Every named schema in the contract. A name here becomes a component in
// openapi.json, and so a named type in Swift: register a schema when the
// phone or the API refers to it by name, including each variant of a union,
// so Swift gets an enum of named cases instead of anonymous ones.
import { z } from "zod";
import * as athlete from "./athlete.ts";
import * as audit from "./audit.ts";
import * as body from "./body.ts";
import * as changes from "./changes.ts";
import * as connectionPreferences from "./connectionPreferences.ts";
import * as attribution from "./attribution.ts";
import * as exercise from "./exercise.ts";
import * as ids from "./ids.ts";
import * as log from "./log.ts";
import * as latest from "./latest.ts";
import * as notes from "./notes.ts";
import * as oauth from "./oauth.ts";
import * as primitives from "./primitives.ts";
import * as nextTarget from "./nextTarget.ts";
import * as programPhase from "./programPhase.ts";
import * as program from "./program.ts";
import * as weekDose from "./weekDose.ts";
import * as target from "./target.ts";
import * as profileRoutes from "./profileRoutes.ts";
import * as programSync from "./programSync.ts";
import * as routes from "./routes.ts";
import * as sessionOverride from "./sessionOverride.ts";
import * as syncRoutes from "./syncRoutes.ts";
import * as vocab from "./vocab.ts";
import { ToolError } from "./mcp/envelope.ts";
import * as feedback from "./feedback.ts";
import { FRIEND_SCHEMAS } from "./friendContract.ts";
import { HOME_SCHEMAS } from "./homeContract.ts";
import * as kept from "./kept.ts";
import { SessionChanges } from "./sessionChanges.ts";

export const NAMED_SCHEMAS = {
  ...ids,
  Lb: primitives.Lb,
  WeightUnit: primitives.WeightUnit,
  Rpe: primitives.Rpe,
  Range: primitives.Range,
  Weekday: primitives.Weekday,
  Goal: primitives.Goal,
  DayKey: primitives.DayKey,
  SlotKey: primitives.SlotKey,
  ...vocab,
  ActorKind: attribution.ActorKind,
  Actor: attribution.Actor,
  CatalogExercise: exercise.CatalogExercise,
  Exercise: exercise.Exercise,
  CustomExerciseSpec: exercise.CustomExerciseSpec,
  CustomExercise: exercise.CustomExercise,
  Constraint: athlete.Constraint,
  Athlete: athlete.Athlete,
  StepsLb: athlete.StepsLb,
  Notify: athlete.Notify,
  Settings: athlete.Settings,
  Gym: athlete.Gym,
  AthleteProfile: athlete.AthleteProfile,
  AppleRevoke: athlete.AppleRevoke,
  SettingsSpec: athlete.SettingsSpec,
  GymSpec: athlete.GymSpec,
  ProgressionDouble: program.ProgressionDouble,
  ProgressionFixed: program.ProgressionFixed,
  ProgressionAi: program.ProgressionAi,
  ProgressionRule: program.ProgressionRule,
  TargetLoad: target.TargetLoad,
  TargetPctE1rm: target.TargetPctE1rm,
  TargetRpe: target.TargetRpe,
  TargetBodyweight: target.TargetBodyweight,
  TargetTime: target.TargetTime,
  TargetDistance: target.TargetDistance,
  TargetAssisted: target.TargetAssisted,
  Target: target.Target,
  WeekDose: weekDose.WeekDose,
  Prescription: program.Prescription,
  ProgramDay: program.ProgramDay,
  Deload: program.Deload,
  PrescriptionSpec: program.PrescriptionSpec,
  ProgramDaySpec: program.ProgramDaySpec,
  PhaseSpec: program.PhaseSpec,
  ProgramSpec: program.ProgramSpec,
  ProgramPhase: programPhase.ProgramPhase,
  Program: program.Program,
  ProgramVersion: program.ProgramVersion,
  NextTarget: nextTarget.NextTarget,
  SessionOverride: sessionOverride.SessionOverride,
  SessionOverrideUpload: sessionOverride.SessionOverrideUpload,
  ProgramVersionUpload: programSync.ProgramVersionUpload,
  ProgramChangeAction: programSync.ProgramChangeAction,
  ProgramChangeRecord: programSync.ProgramChangeRecord,
  ProgramUpload: programSync.ProgramUpload,
  ProgramRecord: programSync.ProgramRecord,
  SwapExerciseOp: changes.SwapExerciseOp,
  UpdatePrescriptionOp: changes.UpdatePrescriptionOp,
  AddExerciseOp: changes.AddExerciseOp,
  RemoveExerciseOp: changes.RemoveExerciseOp,
  ReorderOp: changes.ReorderOp,
  UpdateDayOp: changes.UpdateDayOp,
  AddDayOp: changes.AddDayOp,
  RemoveDayOp: changes.RemoveDayOp,
  SetDeloadOp: changes.SetDeloadOp,
  SetWeeksOp: changes.SetWeeksOp,
  SetProgressionOp: changes.SetProgressionOp,
  SetScheduleOp: changes.SetScheduleOp,
  ChangeOp: changes.ChangeOp,
  ProgramChange: changes.ProgramChange,
  ScaleLoadOp: changes.ScaleLoadOp,
  ChangeSetsOp: changes.ChangeSetsOp,
  SetLoadOp: changes.SetLoadOp,
  AdjustSwapExerciseOp: changes.AdjustSwapExerciseOp,
  SkipExerciseOp: changes.SkipExerciseOp,
  SkipDayOp: changes.SkipDayOp,
  MoveDayOp: changes.MoveDayOp,
  AddFromDayOp: changes.AddFromDayOp,
  AdjustOp: changes.AdjustOp,
  SessionAdjustment: changes.SessionAdjustment,
  SetType: log.SetType,
  LoggedVia: log.LoggedVia,
  ReadinessBand: log.ReadinessBand,
  LoggedSet: log.LoggedSet,
  PrescriptionSnapshot: log.PrescriptionSnapshot,
  SessionExercise: log.SessionExercise,
  Session: log.Session,
  NoteTargetType: notes.NoteTargetType,
  NoteTarget: notes.NoteTarget,
  NoteKind: notes.NoteKind,
  ReportKind: notes.ReportKind,
  ReportPeriod: notes.ReportPeriod,
  ReportLift: notes.ReportLift,
  ReportSections: notes.ReportSections,
  Report: notes.Report,
  Note: notes.Note,
  MetricType: body.MetricType,
  Metric: body.Metric,
  ReadinessInput: body.ReadinessInput,
  Readiness: body.Readiness,
  DataSourceProvider: body.DataSourceProvider,
  DataSource: body.DataSource,
  MetricUpload: body.MetricUpload,
  MetricBatch: body.MetricBatch,
  Scope: audit.Scope,
  AiConnection: audit.AiConnection,
  ConnectionPreferences: connectionPreferences.ConnectionPreferences,
  DiffItem: audit.DiffItem,
  Diff: audit.Diff,
  ProposalStatus: audit.ProposalStatus,
  ProposalRejection: audit.ProposalRejection,
  ProposalAcceptance: audit.ProposalAcceptance,
  UndoRequest: audit.UndoRequest,
  NewProgramProposal: audit.NewProgramProposal,
  ProgramChangeProposal: audit.ProgramChangeProposal,
  SessionAdjustmentProposal: audit.SessionAdjustmentProposal,
  Proposal: audit.Proposal,
  ChangeAction: audit.ChangeAction,
  ChangeEvent: audit.ChangeEvent,
  ToolError,
  HttpError: routes.HttpError,
  SessionList: routes.SessionList,
  SessionChanges,
  SessionSaved: routes.SessionSaved,
  ProposalList: routes.ProposalList,
  Latest: latest.Latest,
  ProgramList: syncRoutes.ProgramList,
  CustomExerciseList: syncRoutes.CustomExerciseList,
  UndoResult: syncRoutes.UndoResult,
  GymList: profileRoutes.GymList,
  ConnectionList: profileRoutes.ConnectionList,
  SavedReport: notes.SavedReport,
  SavedReportList: profileRoutes.SavedReportList,
  ConsentDetails: oauth.ConsentDetails,
  ConsentDecision: oauth.ConsentDecision,
  ConsentRedirect: oauth.ConsentRedirect,
  ProtectedResourceMetadata: oauth.ProtectedResourceMetadata,
  Feedback: feedback.Feedback,
  FeedbackSpec: feedback.FeedbackSpec,
  Kept: kept.Kept,
  KeptItem: kept.KeptItem,
  KeptItemsSpec: kept.KeptItemsSpec,
  KeptFileStamp: kept.KeptFileStamp,
  KeptFileSpec: kept.KeptFileSpec,
  KeptFile: kept.KeptFile,
  StoredMetric: kept.StoredMetric,
  MetricList: kept.MetricList,
  ...FRIEND_SCHEMAS,
  ...HOME_SCHEMAS,
} satisfies Record<string, z.ZodType>;

export type SchemaName = keyof typeof NAMED_SCHEMAS;

/** The registry openapi.json is generated from. Each schema's id is its name above. */
export function contractRegistry(): z.core.$ZodRegistry<{ id: string }> {
  const registry = z.registry<{ id: string }>();
  for (const [id, schema] of Object.entries(NAMED_SCHEMAS)) {
    registry.add(schema, { id });
  }
  return registry;
}
