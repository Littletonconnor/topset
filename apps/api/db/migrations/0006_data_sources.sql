CREATE TABLE "topset"."data_sources" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"provider" text NOT NULL,
	"status" text NOT NULL,
	"last_sync_at" timestamp (3) with time zone,
	CONSTRAINT "data_sources_athlete_id_id_pk" PRIMARY KEY("athlete_id","id"),
	CONSTRAINT "data_sources_athlete_id_provider_unique" UNIQUE("athlete_id","provider")
);
--> statement-breakpoint
ALTER TABLE "topset"."data_sources" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."data_sources" ADD CONSTRAINT "data_sources_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;