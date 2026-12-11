CREATE TABLE "topset"."change_events" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"at" timestamp (3) with time zone NOT NULL,
	"actor" jsonb NOT NULL,
	"connection_id" text,
	"action" text NOT NULL,
	"entity_type" text NOT NULL,
	"entity_id" text NOT NULL,
	"summary" text NOT NULL,
	"reason" text,
	"before" jsonb,
	"after" jsonb,
	"undoable" boolean NOT NULL,
	"revert_of" text,
	"reverted_by" text,
	CONSTRAINT "change_events_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."change_events" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."ai_connections" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"client" text NOT NULL,
	"display_name" text NOT NULL,
	"oauth_client_id" text NOT NULL,
	"scopes" jsonb NOT NULL,
	"auto_accept" text DEFAULT 'off' NOT NULL,
	"save_reports" boolean DEFAULT true NOT NULL,
	"last_used_at" timestamp (3) with time zone,
	"revoked_at" timestamp (3) with time zone,
	CONSTRAINT "ai_connections_athlete_id_id_pk" PRIMARY KEY("athlete_id","id"),
	CONSTRAINT "ai_connections_athlete_id_oauth_client_id_unique" UNIQUE("athlete_id","oauth_client_id")
);
--> statement-breakpoint
ALTER TABLE "topset"."ai_connections" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."idempotency_keys" (
	"athlete_id" text NOT NULL,
	"connection_id" text NOT NULL,
	"key" text NOT NULL,
	"tool" text NOT NULL,
	"input_hash" text NOT NULL,
	"result" jsonb NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "idempotency_keys_athlete_id_connection_id_key_pk" PRIMARY KEY("athlete_id","connection_id","key")
);
--> statement-breakpoint
ALTER TABLE "topset"."idempotency_keys" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE TABLE "topset"."proposals" (
	"id" text NOT NULL,
	"athlete_id" text NOT NULL,
	"created_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"created_by" jsonb NOT NULL,
	"updated_at" timestamp (3) with time zone DEFAULT now() NOT NULL,
	"updated_by" jsonb NOT NULL,
	"rev" integer DEFAULT 0 NOT NULL,
	"deleted_at" timestamp (3) with time zone,
	"connection_id" text NOT NULL,
	"author" jsonb NOT NULL,
	"kind" text NOT NULL,
	"program_id" text,
	"base_version_id" text,
	"subject" text NOT NULL,
	"title" text NOT NULL,
	"reason" text NOT NULL,
	"payload" jsonb NOT NULL,
	"diff" jsonb NOT NULL,
	"warnings" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"status" text NOT NULL,
	"decided_at" timestamp (3) with time zone,
	"decided_by" jsonb,
	"decision_note" text,
	"edited_by_user" boolean DEFAULT false NOT NULL,
	"result_version_id" text,
	"expires_at" timestamp (3) with time zone NOT NULL,
	"idempotency_key" text NOT NULL,
	CONSTRAINT "proposals_athlete_id_id_pk" PRIMARY KEY("athlete_id","id")
);
--> statement-breakpoint
ALTER TABLE "topset"."proposals" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
ALTER TABLE "topset"."change_events" ADD CONSTRAINT "change_events_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."ai_connections" ADD CONSTRAINT "ai_connections_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."idempotency_keys" ADD CONSTRAINT "idempotency_keys_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "topset"."proposals" ADD CONSTRAINT "proposals_athlete_id_athletes_id_fk" FOREIGN KEY ("athlete_id") REFERENCES "topset"."athletes"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "change_events_athlete_id_at_index" ON "topset"."change_events" USING btree ("athlete_id","at");--> statement-breakpoint
CREATE INDEX "change_events_athlete_id_entity_type_entity_id_index" ON "topset"."change_events" USING btree ("athlete_id","entity_type","entity_id");--> statement-breakpoint
CREATE INDEX "idempotency_keys_athlete_id_connection_id_created_at_index" ON "topset"."idempotency_keys" USING btree ("athlete_id","connection_id","created_at");--> statement-breakpoint
CREATE UNIQUE INDEX "proposals_one_pending" ON "topset"."proposals" USING btree ("athlete_id","connection_id","kind","subject") WHERE status = 'pending';--> statement-breakpoint
CREATE INDEX "proposals_athlete_id_status_created_at_index" ON "topset"."proposals" USING btree ("athlete_id","status","created_at");--> statement-breakpoint
CREATE INDEX "proposals_athlete_id_connection_id_created_at_index" ON "topset"."proposals" USING btree ("athlete_id","connection_id","created_at");