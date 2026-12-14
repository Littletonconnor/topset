-- A program runs on set weekdays or on any days, in order. Existing versions keep their weekdays.
ALTER TABLE "topset"."program_versions" ADD COLUMN "schedule" text DEFAULT 'set_days' NOT NULL;
