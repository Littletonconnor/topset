CREATE TABLE "topset"."free_access" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"target" text NOT NULL,
	"months" integer,
	"joined_before" timestamp (3) with time zone,
	CONSTRAINT "free_access_athlete_id_target_pk" PRIMARY KEY("athlete_id","target")
);
--> statement-breakpoint
ALTER TABLE "topset"."free_access" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."free_access" ADD CONSTRAINT "free_access_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "free_access_target_index" ON "topset"."free_access" USING btree ("target");