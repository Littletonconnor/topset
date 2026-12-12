-- RPE is whole numbers only, 6 to 10. Values round to the nearest whole
-- number and a half step rounds up (8.5 becomes 9), the same as RPE.whole
-- on the phone.
-- Logged sets, and every RPE target stored in jsonb (program days, a set's
-- plan, an exercise's prescription, week-only overrides, pending
-- proposals). Each changed row gets a new rev and updated_at so readers
-- that sync by either one pick the new value up. The change log keeps its
-- history as it was.
CREATE FUNCTION "topset"."rpe_whole"(doc jsonb, under_rpe boolean DEFAULT false) RETURNS jsonb
LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE
  result jsonb;
  item record;
BEGIN
  CASE jsonb_typeof(doc)
    WHEN 'number' THEN
      IF under_rpe THEN
        RETURN to_jsonb(round((doc #>> '{}')::numeric));
      END IF;
      RETURN doc;
    WHEN 'object' THEN
      result := '{}'::jsonb;
      FOR item IN SELECT key, value FROM jsonb_each(doc) LOOP
        result := result || jsonb_build_object(item.key, "topset"."rpe_whole"(item.value, under_rpe OR item.key = 'rpe'));
      END LOOP;
      RETURN result;
    WHEN 'array' THEN
      SELECT coalesce(jsonb_agg("topset"."rpe_whole"(value, under_rpe) ORDER BY ord), '[]'::jsonb)
      INTO result FROM jsonb_array_elements(doc) WITH ORDINALITY AS t(value, ord);
      RETURN result;
    ELSE
      RETURN doc;
  END CASE;
END
$$;
--> statement-breakpoint
UPDATE "topset"."sets"
SET "rpe" = round("rpe"::numeric), "rev" = "rev" + 1, "updated_at" = now()
WHERE "rpe" IS NOT NULL AND "rpe" <> trunc("rpe");
--> statement-breakpoint
UPDATE "topset"."sets"
SET "planned" = "topset"."rpe_whole"("planned"), "rev" = "rev" + 1, "updated_at" = now()
WHERE "planned" IS NOT NULL AND "planned" <> "topset"."rpe_whole"("planned");
--> statement-breakpoint
UPDATE "topset"."session_exercises"
SET "prescribed" = "topset"."rpe_whole"("prescribed"), "rev" = "rev" + 1, "updated_at" = now()
WHERE "prescribed" IS NOT NULL AND "prescribed" <> "topset"."rpe_whole"("prescribed");
--> statement-breakpoint
UPDATE "topset"."program_versions"
SET "days" = "topset"."rpe_whole"("days"), "rev" = "rev" + 1, "updated_at" = now()
WHERE "days" <> "topset"."rpe_whole"("days");
--> statement-breakpoint
UPDATE "topset"."session_overrides"
SET "changes" = "topset"."rpe_whole"("changes"), "rev" = "rev" + 1, "updated_at" = now()
WHERE "changes" <> "topset"."rpe_whole"("changes");
--> statement-breakpoint
UPDATE "topset"."proposals"
SET "payload" = "topset"."rpe_whole"("payload"), "rev" = "rev" + 1, "updated_at" = now()
WHERE "payload" <> "topset"."rpe_whole"("payload");
--> statement-breakpoint
DROP FUNCTION "topset"."rpe_whole"(jsonb, boolean);
