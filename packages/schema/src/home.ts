// Home's layout: the lifter's widgets, stacks and the one AI stack, in the
// order the lifter placed them. Only
// the lifter writes it, on the phone; the server keeps it so an AI can read
// what the lifter keeps on Home. Today's card is not part of it: it is pinned
// and cannot be moved.
import { z } from "zod";
import { AthleteID, ExerciseID, InsightID, LifterGoalID } from "./ids.ts";
import { Instant } from "./primitives.ts";

/** small: one column, one row. medium: two columns, one row. large: two columns, two rows. */
export const WidgetSize = z.enum(["small", "medium", "large"]);

/** The built-in widgets, each answering one question. */
export const WidgetType = z.enum([
  "strength",
  "week",
  "calendar",
  "records",
  "volume",
  "program",
  "consistency",
  "recovery",
  "bodyweight",
  "goal",
  "wilks",
]);

/** A widget and what it shows: the lifts for Strength, the goal for Goal, otherwise nothing. */
export const BuiltInWidget = z.object({
  type: WidgetType,
  /** Older phones' one Strength lift, set for them, never chosen; read exercise_ids. */
  exercise_id: ExerciseID.nullable(),
  /** Strength's lifts, in the order the lifter chose them. Absent or empty: the three most-trained. */
  exercise_ids: z.array(ExerciseID).max(3).optional(),
  goal_id: LifterGoalID.nullable(),
});

const itemId = z.string().min(1).max(40);

export const WidgetItem = z.object({ kind: z.literal("widget"), id: itemId, size: WidgetSize, widget: BuiltInWidget });
/** An insight the lifter pinned out of the AI stack. */
export const PinnedInsightItem = z.object({
  kind: z.literal("insight"),
  id: itemId,
  size: WidgetSize,
  insight_id: InsightID,
});
/** Widgets of one size dropped on each other; pages sideways. */
export const StackItem = z.object({
  kind: z.literal("stack"),
  id: itemId,
  size: WidgetSize,
  widgets: z.array(BuiltInWidget).min(2).max(6),
});
/** Where the connected AIs' findings land. At most one. */
export const AiStackItem = z.object({ kind: z.literal("ai_stack"), id: itemId, size: z.enum(["medium", "large"]) });

export const HomeItem = z.discriminatedUnion("kind", [WidgetItem, PinnedInsightItem, StackItem, AiStackItem]);

/** When an AI looks at Home. Only `HOME_CADENCES` come due; the rest are what older apps could switch on. */
export const Cadence = z.enum(["before_training", "after_training", "weekly", "monthly", "end_of_block"]);

/** How long the lifter has trained, which picks Home's starting widgets and what an AI stresses. */
export const LifterStage = z.enum(["beginner", "building", "advanced"]);

export const HomeLayout = z.object({
  athlete_id: AthleteID,
  items: z
    .array(HomeItem)
    .max(20)
    .refine((items) => items.filter((item) => item.kind === "ai_stack").length <= 1, "At most one AI stack."),
  /** null until the lifter first edits Home; until then Topset adds widgets as they become eligible. */
  edited_at: Instant.nullable(),
  /** What an older app switched on. Kept so its layout still saves; nothing reads it. */
  cadences: z.array(Cadence),
  updated_at: Instant,
});

/** The layout as the phone sends it, whole. */
export const HomeLayoutSpec = HomeLayout.pick({ items: true, edited_at: true, cadences: true });

/** The looks back every AI gives: each week, and when a program ends. */
export const HOME_CADENCES: readonly Cadence[] = ["weekly", "end_of_block"];

export type WidgetType = z.infer<typeof WidgetType>;
export type BuiltInWidget = z.infer<typeof BuiltInWidget>;
export type HomeItem = z.infer<typeof HomeItem>;
export type Cadence = z.infer<typeof Cadence>;
export type LifterStage = z.infer<typeof LifterStage>;
export type HomeLayout = z.infer<typeof HomeLayout>;
export type HomeLayoutSpec = z.infer<typeof HomeLayoutSpec>;
