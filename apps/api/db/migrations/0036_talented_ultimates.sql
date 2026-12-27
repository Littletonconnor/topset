CREATE TABLE "topset"."automatic_challenges" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"kind" text NOT NULL,
	"starts_on" date,
	"off_on" date,
	CONSTRAINT "automatic_challenges_athlete_id_kind_pk" PRIMARY KEY("athlete_id","kind")
);
--> statement-breakpoint
ALTER TABLE "topset"."automatic_challenges" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."automatic_months" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"kind" text NOT NULL,
	"month" date NOT NULL,
	"won" boolean NOT NULL,
	"weeks_won" integer,
	"weeks" integer,
	"score" double precision,
	CONSTRAINT "automatic_months_athlete_id_kind_month_pk" PRIMARY KEY("athlete_id","kind","month")
);
--> statement-breakpoint
ALTER TABLE "topset"."automatic_months" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."automatic_challenges" ADD CONSTRAINT "automatic_challenges_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."automatic_months" ADD CONSTRAINT "automatic_months_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;