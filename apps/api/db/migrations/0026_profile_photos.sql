CREATE TABLE "topset"."profile_photos" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"version" text NOT NULL,
	"jpeg" "bytea" NOT NULL,
	CONSTRAINT "profile_photos_athlete_id_pk" PRIMARY KEY("athlete_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."profile_photos" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."profile_photos" ADD CONSTRAINT "profile_photos_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;