// What publish_insight and update_insight both check before writing: the
// figures resolved, the action built, and the words linted and held to the
// figures' numbers.
import type { InsightTemplate } from "@topset/schema/insight.ts";
import type { FigureRef, InsightAction, InsightActionInput, InsightFigure } from "@topset/schema/insightParts.ts";
import type { Caller, Deps } from "./caller.ts";
import { isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { resolveAction } from "./insightActions.ts";
import { checkInsightText } from "./insightChecks.ts";
import { resolveFigures } from "./insightFigures.ts";

export interface ContentRequest {
  readonly template: InsightTemplate;
  readonly headline: string;
  readonly body?: string | undefined;
  readonly figures: readonly FigureRef[];
  readonly action?: InsightActionInput | undefined;
  /** An update that names no action keeps this one. */
  readonly kept?: InsightAction | null;
}

export interface Content {
  readonly headline: string;
  readonly body: string | null;
  readonly figures: InsightFigure[];
  readonly action: InsightAction | null;
}

export async function checkedContent(deps: Deps, caller: Caller, request: ContentRequest): Promise<Content | Failure> {
  const figures = await resolveFigures(deps, caller, request.figures);
  if (isFailure(figures)) {
    return figures;
  }
  const text = { headline: request.headline, body: request.body ?? null };
  const textProblem = checkInsightText(text, figures);
  if (textProblem !== null) {
    return textProblem;
  }
  const action =
    request.action === undefined && request.kept !== undefined
      ? request.kept
      : await resolveAction(deps, caller, { input: request.action, template: request.template });
  return isFailure(action) ? action : { ...text, figures, action };
}
