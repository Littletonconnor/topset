// The HTTP status for each way a service can refuse, so every route answers
// the same refusal with the same status.
import type { Failure } from "../services/failures.ts";

const STATUS_OF: Record<Failure["error"]["code"], 400 | 403 | 404 | 409 | 429> = {
  invalid_input: 400,
  unknown_exercise: 400,
  unknown_lift: 400,
  lint_failed: 400,
  period_open: 409,
  not_found: 404,
  stale_base_version: 409,
  not_allowed: 409,
  not_owner: 403,
  scope_missing: 403,
  rate_limited: 429,
  unsupported_number: 400,
  stack_full: 409,
  suppressed: 409,
};

export const failureStatus = (failure: Failure): 400 | 403 | 404 | 409 | 429 => STATUS_OF[failure.error.code];
