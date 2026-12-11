CREATE TABLE "topset"."custom_exercises" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"name" text NOT NULL,
	"aliases" jsonb NOT NULL,
	"movement_pattern" text NOT NULL,
	"primary_muscles" jsonb NOT NULL,
	"secondary_muscles" jsonb NOT NULL,
	"equipment" jsonb NOT NULL,
	"loading_type" text NOT NULL,
	"mechanic" text NOT NULL,
	"laterality" text NOT NULL,
	"tracking" text NOT NULL,
	"icon" text NOT NULL,
	"equipment_badge" text NOT NULL,
	CONSTRAINT "custom_exercises_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."custom_exercises" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."session_overrides" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"program_id" text NOT NULL,
	"week" integer NOT NULL,
	"day_key" text NOT NULL,
	"changes" jsonb NOT NULL,
	"proposal_id" text,
	CONSTRAINT "session_overrides_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."session_overrides" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."custom_exercises" ADD CONSTRAINT "custom_exercises_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."session_overrides" ADD CONSTRAINT "session_overrides_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."session_overrides" ADD CONSTRAINT "session_overrides_athlete_id_program_id_programs_athlete_id_id_fk" FOREIGN KEY ("athlete_id","program_id") REFERENCES "topset"."programs"("athlete_id","id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "session_overrides_athlete_id_program_id_index" ON "topset"."session_overrides" USING btree ("athlete_id","program_id");