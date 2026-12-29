// Home's named schemas, spread into NAMED_SCHEMAS in contract.ts: the layout,
// goals, insights and each variant of their tagged unions, so Swift gets a
// named type for each.
import type { z } from "zod";
import { FeatureList } from "./features.ts";
import * as home from "./home.ts";
import * as insight from "./insight.ts";
import * as insightParts from "./insightParts.ts";
import * as lifterGoal from "./lifterGoal.ts";

export const HOME_SCHEMAS = {
  FeatureList,
  WidgetSize: home.WidgetSize,
  WidgetType: home.WidgetType,
  BuiltInWidget: home.BuiltInWidget,
  WidgetItem: home.WidgetItem,
  PinnedInsightItem: home.PinnedInsightItem,
  StackItem: home.StackItem,
  AiStackItem: home.AiStackItem,
  HomeItem: home.HomeItem,
  Cadence: home.Cadence,
  LifterStage: home.LifterStage,
  HomeLayout: home.HomeLayout,
  HomeLayoutSpec: home.HomeLayoutSpec,
  InsightTemplate: insight.InsightTemplate,
  InsightKind: insight.InsightKind,
  TopicKind: insight.TopicKind,
  InsightTopic: insight.InsightTopic,
  InsightSeries: insight.InsightSeries,
  TemporaryLifecycle: insight.TemporaryLifecycle,
  RecurringLifecycle: insight.RecurringLifecycle,
  PersistentLifecycle: insight.PersistentLifecycle,
  Lifecycle: insight.Lifecycle,
  InsightQuestion: insight.InsightQuestion,
  InsightStatus: insight.InsightStatus,
  Insight: insight.Insight,
  InsightEventKind: insight.InsightEventKind,
  InsightEventSpec: insight.InsightEventSpec,
  Suppression: insight.Suppression,
  InsightList: insight.InsightList,
  FigureMetric: insightParts.FigureMetric,
  InsightFigure: insightParts.InsightFigure,
  InsightActionKind: insightParts.InsightActionKind,
  InsightAction: insightParts.InsightAction,
  E1rmGoal: lifterGoal.E1rmGoal,
  BodyweightGoal: lifterGoal.BodyweightGoal,
  LiftSetGoal: lifterGoal.LiftSetGoal,
  TrackableGoal: lifterGoal.TrackableGoal,
  GoalTarget: lifterGoal.GoalTarget,
  LifterGoal: lifterGoal.LifterGoal,
  LifterGoalSpec: lifterGoal.LifterGoalSpec,
  LifterGoalList: lifterGoal.LifterGoalList,
} satisfies Record<string, z.ZodType>;
