CREATE TABLE "topset"."friend_requests" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"asked_id" text NOT NULL,
	"declined_at" timestamp (3) with time zone,
	CONSTRAINT "friend_requests_athlete_id_asked_id_pk" PRIMARY KEY("athlete_id","asked_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."friend_requests" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."friend_sharing" ADD COLUMN "friends_of_friends" boolean;--> statement-breakpoint
ALTER TABLE "topset"."friendships" ADD COLUMN "said_yes" boolean DEFAULT false NOT NULL;--> statement-breakpoint
ALTER TABLE "topset"."friend_requests" ADD CONSTRAINT "friend_requests_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."friend_requests" ADD CONSTRAINT "friend_requests_asked_id_athletes_id_fk" FOREIGN KEY ("asked_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "friend_requests_asked_id_index" ON "topset"."friend_requests" USING btree ("asked_id");