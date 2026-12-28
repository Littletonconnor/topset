-- Every column a lifter's training history is read from, kept in the indexes that find it. Drizzle can't write INCLUDE,
-- so src/db/sessions.ts names these in a comment. They take over from three plain indexes the next migration drops.
CREATE INDEX "sessions_history" ON "topset"."sessions" USING btree ("athlete_id","local_date") INCLUDE ("id","rev","updated_at","status","started_at","bodyweight_lb","day_key","source","deleted_at");--> statement-breakpoint
CREATE INDEX "session_exercises_history" ON "topset"."session_exercises" USING btree ("athlete_id","session_id") INCLUDE ("id","exercise_id","slot_key","position","deleted_at");--> statement-breakpoint
CREATE INDEX "sets_history" ON "topset"."sets" USING btree ("athlete_id","session_exercise_id") INCLUDE ("position","type","amrap","load_lb","load_in_doubt","reps","rpe","side","duration_s","distance_m","deleted_at");--> statement-breakpoint
-- An index answers alone only for pages vacuum has seen. By default that waits until a fifth of the table is new, which
-- on a large table is months of workouts.
ALTER TABLE "topset"."sessions" SET (autovacuum_vacuum_scale_factor = 0.02, autovacuum_vacuum_insert_scale_factor = 0.02);--> statement-breakpoint
ALTER TABLE "topset"."session_exercises" SET (autovacuum_vacuum_scale_factor = 0.02, autovacuum_vacuum_insert_scale_factor = 0.02);--> statement-breakpoint
ALTER TABLE "topset"."sets" SET (autovacuum_vacuum_scale_factor = 0.02, autovacuum_vacuum_insert_scale_factor = 0.02);
