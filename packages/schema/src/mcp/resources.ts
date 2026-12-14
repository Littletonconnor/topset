// The six MCP resources. Everything in one is also reachable through a tool,
// for clients that never read resources.
import type { Scope } from "../audit.ts";

export interface ResourceContract {
  readonly name: string;
  readonly uri: string;
  readonly title: string;
  readonly description: string;
  readonly mimeType: string;
  /** Left out of resources/list without it. null: anyone connected may read it. */
  readonly scope: Scope | null;
}

export const GLOSSARY_URI = "topset://glossary";
export const PROGRAM_SCHEMA_URI = "topset://schema/program";
export const EXERCISES_URI = "topset://exercises";
export const ATHLETE_URI = "topset://athlete";
export const INSIGHT_TEMPLATES_URI = "topset://insight-templates";
export const METHODOLOGY_URI = "topset://methodology";

export const RESOURCES: readonly ResourceContract[] = [
  {
    name: "glossary",
    uri: GLOSSARY_URI,
    title: "Topset glossary",
    description:
      "The vocabulary and notation every summary uses: sets, RPE, e1RM, hard sets, records, programming terms.",
    mimeType: "text/markdown",
    scope: null,
  },
  {
    name: "methodology",
    uri: METHODOLOGY_URI,
    title: "How Topset trains",
    description:
      "The training rules the app runs without AI, with evidence grades: sets per muscle, reps, effort, calibration of new lifts, progression, stalls, deloads, warm-ups.",
    mimeType: "text/markdown",
    scope: null,
  },
  {
    name: "program-schema",
    uri: PROGRAM_SCHEMA_URI,
    title: "Program JSON Schema",
    description: "The shape of the program validate_program and propose_program take, with every field described.",
    mimeType: "application/schema+json",
    scope: null,
  },
  {
    name: "exercises",
    uri: EXERCISES_URI,
    title: "Exercise catalog",
    description:
      "Every exercise with its id, pattern, muscles and equipment: the lifter's own first, then the catalog. search_exercises filters it and adds the lifter's history.",
    mimeType: "application/json",
    scope: null,
  },
  {
    name: "athlete",
    uri: ATHLETE_URI,
    title: "Lifter profile",
    description: "The same as get_athlete: goal, experience, schedule, constraints, gym and this connection's scopes.",
    mimeType: "application/json",
    scope: "training:read",
  },
  {
    name: "insight-templates",
    uri: INSIGHT_TEMPLATES_URI,
    title: "Home insight templates",
    description:
      "The nine templates an AI posts to Home with, the five kinds the lifter sees, the figures each takes, the one action, and the limits.",
    mimeType: "text/markdown",
    scope: null,
  },
];
