ALTER TABLE "topset"."friend_requests" ADD COLUMN "from_list" boolean DEFAULT false NOT NULL;--> statement-breakpoint
ALTER TABLE "topset"."friend_sharing" ADD COLUMN "listed" boolean;