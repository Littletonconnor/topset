CREATE TABLE "topset"."link_pictures" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"code" text NOT NULL,
	"version" text NOT NULL,
	"jpeg" "bytea" NOT NULL,
	CONSTRAINT "link_pictures_athlete_id_code_pk" PRIMARY KEY("athlete_id","code"),
	CONSTRAINT "link_pictures_code_unique" UNIQUE("code")
);
--> statement-breakpoint
ALTER TABLE "topset"."link_pictures" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."workout_links" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"code" text NOT NULL,
	"session_id" text NOT NULL,
	"kind" text NOT NULL,
	"name" text NOT NULL,
	"detail" text,
	"lines" jsonb NOT NULL,
	CONSTRAINT "workout_links_athlete_id_code_pk" PRIMARY KEY("athlete_id","code"),
	CONSTRAINT "workout_links_code_unique" UNIQUE("code")
);
--> statement-breakpoint
ALTER TABLE "topset"."workout_links" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."link_pictures" ADD CONSTRAINT "link_pictures_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."workout_links" ADD CONSTRAINT "workout_links_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;