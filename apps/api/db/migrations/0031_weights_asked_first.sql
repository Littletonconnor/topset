-- Weights are shared with friends from the start now. Everyone already here joined
-- while they started off, and some were told so, so their weights stay off until they
-- say yes in the app: no row would read as the new defaults, so they get one.
INSERT INTO "topset"."friend_sharing" ("athlete_id", "created_by", "updated_by", "days", "workouts", "strength", "weights")
SELECT "athletes"."id", "system"."actor", "system"."actor", true, true, true, false
FROM "topset"."athletes"
CROSS JOIN (SELECT '{"kind": "system", "connection_id": null, "name": "Topset"}'::jsonb AS "actor") AS "system"
ON CONFLICT ("athlete_id") DO NOTHING;
