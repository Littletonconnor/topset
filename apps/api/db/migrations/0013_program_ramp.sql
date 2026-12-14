-- A program can ramp: RPE and sets climb through the block. Existing versions stay as written.
ALTER TABLE "topset"."program_versions" ADD COLUMN "ramp" boolean DEFAULT false NOT NULL;
