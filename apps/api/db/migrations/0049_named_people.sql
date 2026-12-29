CREATE TABLE "topset"."feature_targets" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"feature" text NOT NULL,
	"target" text NOT NULL,
	"percent" integer,
	CONSTRAINT "feature_targets_athlete_id_feature_target_pk" PRIMARY KEY("athlete_id","feature","target")
);
--> statement-breakpoint
ALTER TABLE "topset"."feature_targets" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."named_people" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"email" text,
	"lifter_id" text,
	"groups" text[] NOT NULL,
	CONSTRAINT "named_people_athlete_id_id_pk" PRIMARY KEY("athlete_id","id"),
	CONSTRAINT "named_people_someone" CHECK ("topset"."named_people"."email" is not null or "topset"."named_people"."lifter_id" is not null)
);
--> statement-breakpoint
ALTER TABLE "topset"."named_people" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."feature_targets" ADD CONSTRAINT "feature_targets_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."named_people" ADD CONSTRAINT "named_people_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "feature_targets_feature_target_index" ON "topset"."feature_targets" USING btree ("feature","target");--> statement-breakpoint
CREATE UNIQUE INDEX "named_people_email_index" ON "topset"."named_people" USING btree ("email");--> statement-breakpoint
CREATE UNIQUE INDEX "named_people_lifter_id_index" ON "topset"."named_people" USING btree ("lifter_id");