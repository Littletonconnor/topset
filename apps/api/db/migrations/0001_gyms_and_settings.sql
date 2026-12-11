CREATE TABLE "topset"."gyms" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"name" text NOT NULL,
	"is_default" boolean NOT NULL,
	"bar_lb" double precision NOT NULL,
	"plates_lb" jsonb NOT NULL,
	"dumbbells" jsonb NOT NULL,
	"machine_step_lb" double precision NOT NULL,
	"equipment" jsonb NOT NULL,
	CONSTRAINT "gyms_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."gyms" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."settings" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"rest_compound_s" integer NOT NULL,
	"rest_accessory_s" integer NOT NULL,
	"rest_autostart" boolean NOT NULL,
	"rpe_prompt" text NOT NULL,
	"default_progression" jsonb NOT NULL,
	"steps_lb" jsonb NOT NULL,
	"suggest_warmups" boolean NOT NULL,
	"show_last_time" boolean NOT NULL,
	"keep_awake" boolean NOT NULL,
	"appearance" text NOT NULL,
	"haptics" text NOT NULL,
	"notify" jsonb NOT NULL,
	"live_activity" boolean NOT NULL,
	CONSTRAINT "settings_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."settings" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."gyms" ADD CONSTRAINT "gyms_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."settings" ADD CONSTRAINT "settings_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "gyms_athlete_id_index" ON "topset"."gyms" USING btree ("athlete_id") WHERE "topset"."gyms"."is_default" and "topset"."gyms"."deleted_at" is null;--> statement-breakpoint
CREATE UNIQUE INDEX "settings_athlete_id_index" ON "topset"."settings" USING btree ("athlete_id") WHERE "topset"."settings"."deleted_at" is null;