ALTER TABLE "topset"."challenge_members" ADD COLUMN "usual_m" double precision;--> statement-breakpoint
ALTER TABLE "topset"."challenge_results" ADD COLUMN "metres" double precision;--> statement-breakpoint
ALTER TABLE "topset"."challenges" ADD COLUMN "goal_m" double precision;--> statement-breakpoint
ALTER TABLE "topset"."challenges" ADD COLUMN "even" boolean DEFAULT false NOT NULL;