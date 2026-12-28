DROP INDEX "topset"."session_exercises_athlete_id_session_id_index";--> statement-breakpoint
DROP INDEX "topset"."sessions_athlete_id_local_date_index";--> statement-breakpoint
DROP INDEX "topset"."sets_athlete_id_session_exercise_id_index";--> statement-breakpoint
CREATE INDEX "friendships_friend_id_index" ON "topset"."friendships" USING btree ("friend_id");--> statement-breakpoint
CREATE INDEX "insight_events_athlete_id_insight_id_index" ON "topset"."insight_events" USING btree ("athlete_id","insight_id");