CREATE TABLE "topset"."goals" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"target" jsonb NOT NULL,
	"by" text,
	"status" text NOT NULL,
	"reached_at" timestamp (3) with time zone,
	CONSTRAINT "goals_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."goals" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."home_layouts" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"items" jsonb NOT NULL,
	"edited_at" timestamp (3) with time zone,
	"cadences" jsonb NOT NULL,
	CONSTRAINT "home_layouts_athlete_id_pk" PRIMARY KEY("athlete_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."home_layouts" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."insight_events" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"insight_id" text NOT NULL,
	"connection_id" text NOT NULL,
	"kind" text NOT NULL,
	"answer" text,
	"at" timestamp (3) with time zone NOT NULL,
	CONSTRAINT "insight_events_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."insight_events" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."insights" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"connection_id" text NOT NULL,
	"author" text NOT NULL,
	"template" text NOT NULL,
	"topic" jsonb NOT NULL,
	"lifecycle" jsonb NOT NULL,
	"series" text,
	"headline" text NOT NULL,
	"body" text,
	"figures" jsonb NOT NULL,
	"action" jsonb,
	"question" jsonb,
	"status" text NOT NULL,
	"pinned" boolean DEFAULT false NOT NULL,
	"outcome" text,
	"expires_at" timestamp (3) with time zone,
	CONSTRAINT "insights_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."insights" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."suppressions" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"rule" text NOT NULL,
	"topic" jsonb,
	"template" text,
	"topic_kind" text,
	"series" text,
	"until" timestamp (3) with time zone,
	CONSTRAINT "suppressions_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."suppressions" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."ai_connections" ADD COLUMN "home_checked_at" timestamp (3) with time zone;--> statement-breakpoint
ALTER TABLE "topset"."goals" ADD CONSTRAINT "goals_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."home_layouts" ADD CONSTRAINT "home_layouts_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."insight_events" ADD CONSTRAINT "insight_events_athlete_id_insight_id_insights_athlete_id_id_fk" FOREIGN KEY ("athlete_id","insight_id") REFERENCES "topset"."insights"("athlete_id","id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."insights" ADD CONSTRAINT "insights_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."suppressions" ADD CONSTRAINT "suppressions_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "insight_events_athlete_id_connection_id_created_at_index" ON "topset"."insight_events" USING btree ("athlete_id","connection_id","created_at");--> statement-breakpoint
CREATE INDEX "insights_athlete_id_status_index" ON "topset"."insights" USING btree ("athlete_id","status");