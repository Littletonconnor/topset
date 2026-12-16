// Blocks with a purpose: the lifter's goal picks the next block from the one
// that just ended. Muscle goals build every block; strength goals go build,
// heavy, test; "both" alternates build and heavy. Main lifts take the rep range
// and effort of the block's purpose.
import type { Range } from "./types.ts";

export type BlockPurpose = "build" | "heavy" | "test";
export type TrainingGoal = "muscle" | "strength" | "both";

/** A test block is one week: a top set on each main lift, then the next build. */
export const TEST_WEEKS = 1;

const NEXT: Readonly<Record<TrainingGoal, Readonly<Record<BlockPurpose, BlockPurpose>>>> = {
  muscle: { build: "build", heavy: "build", test: "build" },
  strength: { build: "heavy", heavy: "test", test: "build" },
  both: { build: "heavy", heavy: "build", test: "build" },
};

/** The block after `finished` for a goal. */
export function nextPurpose(goal: TrainingGoal, finished: BlockPurpose): BlockPurpose {
  return NEXT[goal][finished];
}

/** The rep range and effort a main lift takes in each kind of block. */
export const PURPOSE_REPS: Readonly<Record<BlockPurpose, { readonly reps: Range; readonly rpe: Range }>> = {
  build: { reps: { min: 8, max: 12 }, rpe: { min: 7, max: 8 } },
  heavy: { reps: { min: 3, max: 6 }, rpe: { min: 8, max: 9 } },
  test: { reps: { min: 1, max: 5 }, rpe: { min: 9, max: 9 } },
};

const NAME: Readonly<Record<BlockPurpose, string>> = { build: "Build", heavy: "Heavy", test: "Test" };
const WHAT: Readonly<Record<BlockPurpose, string>> = {
  build: "More sets, moderate reps",
  heavy: "Fewer reps, heavier loads",
  test: "A top set to RPE 9 on each main lift",
};

/** Why a main lift takes the block's reps, for the change's reason. */
export const PURPOSE_WHY: Readonly<Record<BlockPurpose, string>> = {
  build: "to add muscle",
  heavy: "to build top-end strength",
  test: "to measure your strength",
};

/** "Build · More sets, moderate reps". */
export function blockPurposeText(purpose: BlockPurpose): string {
  return `${NAME[purpose]} · ${WHAT[purpose]}`;
}

/** "Build". */
export function blockPurposeName(purpose: BlockPurpose): string {
  return NAME[purpose];
}
