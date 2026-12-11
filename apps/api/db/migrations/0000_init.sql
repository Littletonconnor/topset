CREATE SCHEMA "topset";
--> statement-breakpoint
CREATE TABLE "topset"."athletes" (
	"id" text PRIMARY KEY NOT NULL,
	"auth_user_id" uuid,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"display_name" text NOT NULL,
	"tz" text NOT NULL,
	"experience" text NOT NULL,
	"goal" text NOT NULL,
	"goal_note" text,
	"schedule" jsonb NOT NULL,
	"constraints" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"bodyweight_lb" double precision,
	"birth_year" integer,
	"sex" text,
	CONSTRAINT "athletes_auth_user_id_unique" UNIQUE("auth_user_id"),
	CONSTRAINT "athletes_owner_is_self" CHECK ("topset"."athletes"."athlete_id" = "topset"."athletes"."id")
);
--> statement-breakpoint
ALTER TABLE "topset"."athletes" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."metrics" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"type" text NOT NULL,
	"value" double precision NOT NULL,
	"measured_at" timestamp (3) with time zone NOT NULL,
	"local_date" date NOT NULL,
	"source_id" text NOT NULL,
	"external_id" text,
	CONSTRAINT "metrics_athlete_id_id_pk" PRIMARY KEY("athlete_id","id"),
	CONSTRAINT "metrics_athlete_id_source_id_external_id_unique" UNIQUE("athlete_id","source_id","external_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."metrics" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."notes" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"target_type" text NOT NULL,
	"target_id" text NOT NULL,
	"kind" text NOT NULL,
	"body" text NOT NULL,
	"pinned" boolean DEFAULT false NOT NULL,
	"report" jsonb,
	CONSTRAINT "notes_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."notes" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."program_versions" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"program_id" text NOT NULL,
	"number" integer NOT NULL,
	"parent_version_id" text,
	"weeks" integer NOT NULL,
	"deload" jsonb,
	"progression" jsonb NOT NULL,
	"effective_from_week" integer NOT NULL,
	"reason" text,
	"proposal_id" text,
	"edited_by_user" boolean DEFAULT false NOT NULL,
	"days" jsonb NOT NULL,
	CONSTRAINT "program_versions_athlete_id_id_pk" PRIMARY KEY("athlete_id","id"),
	CONSTRAINT "program_versions_athlete_id_program_id_number_unique" UNIQUE("athlete_id","program_id","number")
);
--> statement-breakpoint
ALTER TABLE "topset"."program_versions" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."programs" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"name" text NOT NULL,
	"goal" text NOT NULL,
	"status" text NOT NULL,
	"current_version_id" text NOT NULL,
	"started_on" date,
	"ended_on" date,
	"origin" text NOT NULL,
	CONSTRAINT "programs_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."programs" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."session_exercises" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"session_id" text NOT NULL,
	"exercise_id" text NOT NULL,
	"slot_key" text,
	"position" integer NOT NULL,
	"superset" text,
	"prescribed" jsonb,
	"note" text,
	CONSTRAINT "session_exercises_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."session_exercises" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."sessions" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"name" text NOT NULL,
	"program_id" text,
	"version_id" text,
	"day_key" text,
	"week" integer,
	"status" text NOT NULL,
	"local_date" date NOT NULL,
	"tz" text NOT NULL,
	"started_at" timestamp (3) with time zone,
	"ended_at" timestamp (3) with time zone,
	"paused_s" integer DEFAULT 0 NOT NULL,
	"source" text NOT NULL,
	"adjustment_id" text,
	"readiness" jsonb,
	"bodyweight_lb" double precision,
	"note" text,
	"health_workout_id" text,
	CONSTRAINT "sessions_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."sessions" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."sets" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"session_exercise_id" text NOT NULL,
	"position" integer NOT NULL,
	"type" text NOT NULL,
	"amrap" boolean DEFAULT false NOT NULL,
	"load_lb" double precision,
	"reps" integer,
	"side" text,
	"duration_s" integer,
	"distance_m" double precision,
	"rpe" double precision,
	"completed_at" timestamp (3) with time zone NOT NULL,
	"logged_via" text NOT NULL,
	"planned" jsonb,
	"edit_count" integer DEFAULT 0 NOT NULL,
	CONSTRAINT "sets_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."sets" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."metrics" ADD CONSTRAINT "metrics_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."notes" ADD CONSTRAINT "notes_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."program_versions" ADD CONSTRAINT "program_versions_athlete_id_program_id_programs_athlete_id_id_fk" FOREIGN KEY ("athlete_id","program_id") REFERENCES "topset"."programs"("athlete_id","id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."programs" ADD CONSTRAINT "programs_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."session_exercises" ADD CONSTRAINT "session_exercises_athlete_id_session_id_sessions_athlete_id_id_fk" FOREIGN KEY ("athlete_id","session_id") REFERENCES "topset"."sessions"("athlete_id","id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."sessions" ADD CONSTRAINT "sessions_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."sets" ADD CONSTRAINT "sets_athlete_id_session_exercise_id_session_exercises_athlete_id_id_fk" FOREIGN KEY ("athlete_id","session_exercise_id") REFERENCES "topset"."session_exercises"("athlete_id","id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "metrics_athlete_id_type_local_date_index" ON "topset"."metrics" USING btree ("athlete_id","type","local_date");--> statement-breakpoint
CREATE INDEX "notes_athlete_id_target_type_target_id_index" ON "topset"."notes" USING btree ("athlete_id","target_type","target_id");--> statement-breakpoint
CREATE INDEX "session_exercises_athlete_id_exercise_id_index" ON "topset"."session_exercises" USING btree ("athlete_id","exercise_id");--> statement-breakpoint
CREATE INDEX "sessions_athlete_id_local_date_index" ON "topset"."sessions" USING btree ("athlete_id","local_date");