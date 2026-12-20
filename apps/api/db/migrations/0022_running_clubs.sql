CREATE TABLE "topset"."club_members" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"club_id" text NOT NULL,
	"state" text NOT NULL,
	"invited_by" text NOT NULL,
	"joined_on" date,
	"left_on" date,
	CONSTRAINT "club_members_athlete_id_club_id_pk" PRIMARY KEY("athlete_id","club_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."club_members" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."club_months" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"club_id" text NOT NULL,
	"month" text NOT NULL,
	"goal_m" double precision NOT NULL,
	CONSTRAINT "club_months_athlete_id_club_id_month_pk" PRIMARY KEY("athlete_id","club_id","month")
);
--> statement-breakpoint
ALTER TABLE "topset"."club_months" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."clubs" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"name" text NOT NULL,
	CONSTRAINT "clubs_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."clubs" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."club_members" ADD CONSTRAINT "club_members_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."club_months" ADD CONSTRAINT "club_months_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."clubs" ADD CONSTRAINT "clubs_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "club_members_club_id_index" ON "topset"."club_members" USING btree ("club_id");--> statement-breakpoint
CREATE UNIQUE INDEX "club_months_club_id_month_index" ON "topset"."club_months" USING btree ("club_id","month");--> statement-breakpoint
CREATE UNIQUE INDEX "clubs_id_index" ON "topset"."clubs" USING btree ("id");