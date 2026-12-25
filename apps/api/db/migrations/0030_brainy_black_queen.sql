CREATE TABLE "topset"."challenge_plays" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"challenge_id" text NOT NULL,
	"played_at" timestamp (3) with time zone NOT NULL,
	"kind" text NOT NULL,
	"to_id" text,
	"move" text,
	"amount" integer,
	"share" double precision,
	CONSTRAINT "challenge_plays_athlete_id_challenge_id_played_at_pk" PRIMARY KEY("athlete_id","challenge_id","played_at")
);
--> statement-breakpoint
ALTER TABLE "topset"."challenge_plays" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."challenge_members" ADD COLUMN "joined_at" timestamp (3) with time zone;--> statement-breakpoint
ALTER TABLE "topset"."challenge_results" ADD COLUMN "side" integer;--> statement-breakpoint
ALTER TABLE "topset"."challenge_results" ADD COLUMN "head_start_m" double precision;--> statement-breakpoint
ALTER TABLE "topset"."challenge_results" ADD COLUMN "squares" integer[];--> statement-breakpoint
ALTER TABLE "topset"."challenge_results" ADD COLUMN "line" integer[];--> statement-breakpoint
ALTER TABLE "topset"."challenge_results" ADD COLUMN "leg_m" double precision;--> statement-breakpoint
ALTER TABLE "topset"."challenge_results" ADD COLUMN "letters" integer;--> statement-breakpoint
ALTER TABLE "topset"."challenges" ADD COLUMN "head_start" boolean DEFAULT false NOT NULL;--> statement-breakpoint
ALTER TABLE "topset"."challenges" ADD COLUMN "playing_for" text;--> statement-breakpoint
ALTER TABLE "topset"."challenges" ADD COLUMN "card" text[];--> statement-breakpoint
ALTER TABLE "topset"."challenge_plays" ADD CONSTRAINT "challenge_plays_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "challenge_plays_challenge_id_index" ON "topset"."challenge_plays" USING btree ("challenge_id");