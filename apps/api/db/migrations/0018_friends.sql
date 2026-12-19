CREATE TABLE "topset"."cheers" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"owner_id" text NOT NULL,
	"session_id" text NOT NULL,
	"cheered_at" timestamp (3) with time zone NOT NULL,
	CONSTRAINT "cheers_athlete_id_owner_id_session_id_pk" PRIMARY KEY("athlete_id","owner_id","session_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."cheers" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."friend_blocks" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"blocked_id" text NOT NULL,
	CONSTRAINT "friend_blocks_athlete_id_blocked_id_pk" PRIMARY KEY("athlete_id","blocked_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."friend_blocks" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."friend_links" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"code" text NOT NULL,
	CONSTRAINT "friend_links_athlete_id_pk" PRIMARY KEY("athlete_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."friend_links" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."friend_reports" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"reported_id" text NOT NULL,
	"reason" text NOT NULL,
	CONSTRAINT "friend_reports_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."friend_reports" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."friend_sharing" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"days" boolean NOT NULL,
	"workouts" boolean NOT NULL,
	"strength" boolean NOT NULL,
	"weights" boolean NOT NULL,
	CONSTRAINT "friend_sharing_athlete_id_pk" PRIMARY KEY("athlete_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."friend_sharing" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."friendships" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"friend_id" text NOT NULL,
	CONSTRAINT "friendships_athlete_id_friend_id_pk" PRIMARY KEY("athlete_id","friend_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."friendships" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."cheers" ADD CONSTRAINT "cheers_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."friend_blocks" ADD CONSTRAINT "friend_blocks_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."friend_links" ADD CONSTRAINT "friend_links_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."friend_reports" ADD CONSTRAINT "friend_reports_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."friend_sharing" ADD CONSTRAINT "friend_sharing_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."friendships" ADD CONSTRAINT "friendships_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."friendships" ADD CONSTRAINT "friendships_friend_id_athletes_id_fk" FOREIGN KEY ("friend_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "cheers_owner_id_session_id_index" ON "topset"."cheers" USING btree ("owner_id","session_id");--> statement-breakpoint
CREATE INDEX "friend_blocks_blocked_id_index" ON "topset"."friend_blocks" USING btree ("blocked_id");--> statement-breakpoint
CREATE UNIQUE INDEX "friend_links_code_index" ON "topset"."friend_links" USING btree ("code");--> statement-breakpoint
CREATE INDEX "friend_reports_created_at_id_index" ON "topset"."friend_reports" USING btree ("created_at","id");