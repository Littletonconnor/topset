CREATE TABLE "topset"."ran_with" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"session_id" text NOT NULL,
	"friend_id" text NOT NULL,
	"state" text NOT NULL,
	"friend_session_id" text,
	CONSTRAINT "ran_with_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."ran_with" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."ran_with" ADD CONSTRAINT "ran_with_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "ran_with_id_index" ON "topset"."ran_with" USING btree ("id");--> statement-breakpoint
CREATE UNIQUE INDEX "ran_with_athlete_id_session_id_friend_id_index" ON "topset"."ran_with" USING btree ("athlete_id","session_id","friend_id");--> statement-breakpoint
CREATE INDEX "ran_with_friend_id_index" ON "topset"."ran_with" USING btree ("friend_id");