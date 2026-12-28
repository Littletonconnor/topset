CREATE TABLE "topset"."kept_files" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"key" text NOT NULL,
	"version" text NOT NULL,
	"size" integer NOT NULL,
	"bytes" "bytea",
	CONSTRAINT "kept_files_athlete_id_key_pk" PRIMARY KEY("athlete_id","key")
);
--> statement-breakpoint
ALTER TABLE "topset"."kept_files" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."kept_items" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"key" text NOT NULL,
	"value" text,
	CONSTRAINT "kept_items_athlete_id_key_pk" PRIMARY KEY("athlete_id","key")
);
--> statement-breakpoint
ALTER TABLE "topset"."kept_items" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."kept_files" ADD CONSTRAINT "kept_files_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."kept_items" ADD CONSTRAINT "kept_items_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "kept_files_athlete_id_updated_at_index" ON "topset"."kept_files" USING btree ("athlete_id","updated_at");--> statement-breakpoint
CREATE INDEX "kept_items_athlete_id_updated_at_index" ON "topset"."kept_items" USING btree ("athlete_id","updated_at");