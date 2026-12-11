// What a write inside a transaction carries: the transaction, who is writing,
// and the one instant every row and log entry of the write is stamped with.
import type { Transaction } from "../db/client.ts";
import type { Caller } from "./caller.ts";

export interface Write {
  readonly tx: Transaction;
  readonly caller: Caller;
  readonly now: Date;
}
