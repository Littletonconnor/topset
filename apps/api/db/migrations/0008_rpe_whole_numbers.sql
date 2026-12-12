-- RPE is whole numbers only, 6 to 10. A half step rounds up: 8.5 becomes 9.
-- Each changed row gets a new rev and updated_at so readers that sync by
-- either one pick the new value up.
UPDATE "topset"."sets"
SET "rpe" = ceil("rpe"), "rev" = "rev" + 1, "updated_at" = now()
WHERE "rpe" IS NOT NULL AND "rpe" <> trunc("rpe");
