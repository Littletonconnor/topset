// What GET /v1/latest answers: each part as its own route sends it, with a tag
// to send back next time. The value is null when the tag the phone sent still stands.
import { z } from "zod";
import { Challenges } from "./challenges.ts";
import { FeatureList } from "./features.ts";
import { FriendsTab } from "./friendsTab.ts";
import { InsightList } from "./insight.ts";
import { LatestTag } from "./latestRoutes.ts";
import { LifterGoalList } from "./lifterGoal.ts";
import { ConnectionList, SavedReportList } from "./profileRoutes.ts";
import { ProposalList } from "./routes.ts";

const part = <T extends z.ZodType>(value: T) => z.object({ tag: LatestTag, value: value.nullable() });

export const Latest = z.object({
  proposals: part(ProposalList),
  connections: part(ConnectionList),
  reports: part(SavedReportList),
  goals: part(LifterGoalList),
  insights: part(InsightList),
  friends: part(FriendsTab),
  challenges: part(Challenges),
  features: part(FeatureList),
});

export type Latest = z.infer<typeof Latest>;
