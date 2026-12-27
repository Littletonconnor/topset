ALTER TABLE "topset"."challenges" ADD COLUMN "begun_at" timestamp (3) with time zone;--> statement-breakpoint
ALTER TABLE "topset"."challenges" ADD COLUMN "days_fixed" boolean DEFAULT false NOT NULL;--> statement-breakpoint
-- Every challenge two people are in has begun, from the first yes, except one on workouts, a lift,
-- miles or minutes whose invite is still open: it waits for the rest, and keeps its days so
-- everything done so far still counts. A game's turns are already being taken, so it goes on.
UPDATE "topset"."challenges" AS c
SET "begun_at" = COALESCE(m."first_yes", c."created_at")
FROM (
  SELECT "challenge_id",
    count(*) FILTER (WHERE "state" IN ('joined', 'left')) AS "in_it",
    bool_or("state" = 'invited') AS "is_open",
    (array_agg("joined_at" ORDER BY "joined_at") FILTER (WHERE "joined_at" IS NOT NULL))[2] AS "first_yes"
  FROM "topset"."challenge_members"
  GROUP BY "challenge_id"
) AS m
WHERE m."challenge_id" = c."id"
  AND m."in_it" >= 2
  AND c."kind" NOT IN ('league', 'goal', 'miles_goal', 'miles_race')
  AND NOT (c."several" AND c."kind" IN ('week', 'duel', 'miles', 'minutes') AND m."is_open" AND c."invited_until" > now());--> statement-breakpoint
UPDATE "topset"."challenges" AS c
SET "days_fixed" = true
FROM "topset"."athletes" AS a
WHERE a."id" = c."athlete_id"
  AND c."begun_at" IS NULL
  AND c."kind" NOT IN ('league', 'goal', 'miles_goal', 'miles_race')
  AND (
    (c."starts" = 'dates' AND c."starts_on" < (c."created_at" AT TIME ZONE a."tz")::date)
    OR (
      SELECT count(*) FROM "topset"."challenge_members" AS m
      WHERE m."challenge_id" = c."id" AND m."state" = 'joined'
    ) >= 2
  );
