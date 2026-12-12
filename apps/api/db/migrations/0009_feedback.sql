CREATE TABLE "topset"."feedback" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"body" text NOT NULL,
	"app_version" text NOT NULL,
	"device" text NOT NULL,
	"screen" text,
	"sent_at" timestamp (3) with time zone NOT NULL,
	CONSTRAINT "feedback_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."feedback" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."feedback" ADD CONSTRAINT "feedback_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "feedback_created_at_id_index" ON "topset"."feedback" USING btree ("created_at","id");