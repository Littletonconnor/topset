CREATE TABLE "topset"."subscriptions" (
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"original_id" text NOT NULL,
	"environment" text NOT NULL,
	"plan" text NOT NULL,
	"expires_at" timestamp (3) with time zone NOT NULL,
	"free" boolean NOT NULL,
	"offer_type" integer,
	"offer_id" text,
	"revoked_at" timestamp (3) with time zone,
	"signed_at" timestamp (3) with time zone NOT NULL,
	"renews" boolean DEFAULT true NOT NULL,
	"grace_until" timestamp (3) with time zone,
	"renewal_signed_at" timestamp (3) with time zone,
	CONSTRAINT "subscriptions_athlete_id_original_id_pk" PRIMARY KEY("athlete_id","original_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."subscriptions" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."subscriptions" ADD CONSTRAINT "subscriptions_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "subscriptions_original_id_index" ON "topset"."subscriptions" USING btree ("original_id");