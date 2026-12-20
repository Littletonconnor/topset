CREATE TABLE "topset"."challenge_members" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"challenge_id" text NOT NULL,
	"state" text NOT NULL,
	"left_on" date,
	"start_lb" double precision,
	"level" text,
	"months_logged" integer,
	"paused" boolean DEFAULT false NOT NULL,
	CONSTRAINT "challenge_members_athlete_id_challenge_id_pk" PRIMARY KEY("athlete_id","challenge_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."challenge_members" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."challenge_plans" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"challenge_id" text NOT NULL,
	"week_of" date NOT NULL,
	"planned" integer NOT NULL,
	CONSTRAINT "challenge_plans_athlete_id_challenge_id_week_of_pk" PRIMARY KEY("athlete_id","challenge_id","week_of")
);
--> statement-breakpoint
ALTER TABLE "topset"."challenge_plans" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."challenge_results" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"challenge_id" text NOT NULL,
	"kind" text NOT NULL,
	"exercise_id" text,
	"from_date" date NOT NULL,
	"to_date" date NOT NULL,
	"score" double precision NOT NULL,
	"gain_pct" double precision,
	"outcome" text NOT NULL,
	"rematch" boolean NOT NULL,
	CONSTRAINT "challenge_results_athlete_id_challenge_id_kind_from_date_pk" PRIMARY KEY("athlete_id","challenge_id","kind","from_date")
);
--> statement-breakpoint
ALTER TABLE "topset"."challenge_results" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."challenges" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"kind" text NOT NULL,
	"exercise_id" text,
	"starts_on" date NOT NULL,
	"ends_on" date NOT NULL,
	"starts" text NOT NULL,
	"invited_until" timestamp (3) with time zone NOT NULL,
	"rematch_of" text,
	"paused_by" text,
	CONSTRAINT "challenges_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."challenges" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."challenge_members" ADD CONSTRAINT "challenge_members_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."challenge_plans" ADD CONSTRAINT "challenge_plans_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."challenge_results" ADD CONSTRAINT "challenge_results_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."challenges" ADD CONSTRAINT "challenges_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "challenge_members_challenge_id_index" ON "topset"."challenge_members" USING btree ("challenge_id");--> statement-breakpoint
CREATE INDEX "challenge_results_challenge_id_index" ON "topset"."challenge_results" USING btree ("challenge_id");--> statement-breakpoint
CREATE UNIQUE INDEX "challenges_id_index" ON "topset"."challenges" USING btree ("id");