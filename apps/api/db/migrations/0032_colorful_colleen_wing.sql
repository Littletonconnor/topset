CREATE TABLE "topset"."program_links" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"code" text NOT NULL,
	"program_id" text NOT NULL,
	CONSTRAINT "program_links_athlete_id_code_pk" PRIMARY KEY("athlete_id","code"),
	CONSTRAINT "program_links_code_unique" UNIQUE("code")
);
--> statement-breakpoint
ALTER TABLE "topset"."program_links" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."program_people" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"program_id" text NOT NULL,
	"group_code" text NOT NULL,
	CONSTRAINT "program_people_athlete_id_program_id_pk" PRIMARY KEY("athlete_id","program_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."program_people" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."program_links" ADD CONSTRAINT "program_links_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."program_people" ADD CONSTRAINT "program_people_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "program_people_group_code_index" ON "topset"."program_people" USING btree ("group_code");