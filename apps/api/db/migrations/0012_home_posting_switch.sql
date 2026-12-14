-- "Post findings to Home" becomes a switch on each AI connection, so the
-- lifter can turn it on or off in the app without signing in again. Posting
-- to Home (home:write) joined the consent page, ticked, on 13 Dec 2026 at
-- 00:45 UTC; connections approved before then were never asked, so they get
-- the default a new connection gets. A connection approved since then keeps
-- what the lifter chose on that page.
ALTER TABLE "topset"."ai_connections" ADD COLUMN "posts_to_home" boolean DEFAULT true NOT NULL;
--> statement-breakpoint
UPDATE "topset"."ai_connections"
SET "posts_to_home" = false
WHERE "created_at" >= '2026-12-13T00:45:56Z' AND NOT "scopes" ? 'home:write';
