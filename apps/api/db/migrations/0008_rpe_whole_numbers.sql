-- RPE is whole numbers only, 6 to 10. A half step rounds up: 8.5 becomes 9.
UPDATE "topset"."sets" SET "rpe" = ceil("rpe") WHERE "rpe" IS NOT NULL AND "rpe" <> trunc("rpe");
