// How to do each lift: cues traced to named coaches, shared by the lifts they are true of.
import { z } from "zod";

/** A key of `sources`. */
const SourceKey = z.string().min(1);

/** One cue, in the order of the rep: when it applies, what to do and why it works. */
const Step = z.strictObject({
  phase: z.string().min(1).max(16),
  cue: z.string().min(1).max(72),
  why: z.string().min(1).max(160),
  source: SourceKey,
});

/** One thing that goes wrong, and what to change. */
const Fix = z.strictObject({ problem: z.string().min(1).max(72), fix: z.string().min(1).max(160), source: SourceKey });

/** packages/catalog/guides.json: every catalog lift points at one guide. */
export const LiftGuides = z.strictObject({
  /** The coach's own article or video. */
  sources: z.record(
    SourceKey,
    z.strictObject({ coach: z.string().min(1), title: z.string().min(1), url: z.url({ protocol: /^https$/ }) }),
  ),
  guides: z.record(z.string(), z.strictObject({ cues: z.array(Step).min(1).max(4), fixes: z.array(Fix).max(4) })),
  /** Exercise id to guide. */
  lifts: z.record(z.string(), z.string()),
});
