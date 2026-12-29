CREATE TABLE "topset"."early_access" (
	"email" text PRIMARY KEY NOT NULL,
	"joined_from" text,
	"created_at" timestamp (3) with time zone NOT NULL
);
--> statement-breakpoint
ALTER TABLE "topset"."early_access" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE INDEX "early_access_created_at_email_index" ON "topset"."early_access" USING btree ("created_at","email");