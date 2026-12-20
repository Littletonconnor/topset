ALTER TABLE "topset"."club_members" ADD COLUMN "invited_on" date;--> statement-breakpoint
ALTER TABLE "topset"."club_members" ADD COLUMN "invite_count" integer DEFAULT 1 NOT NULL;--> statement-breakpoint
ALTER TABLE "topset"."clubs" ADD COLUMN "closed_on" date;