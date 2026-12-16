// add_exercise: one of the lifter's own exercises, made by their AI when the
// catalog has no match. It lands at once, like one made in the app's chooser,
// and borrows a catalog lift's drawing so it looks like the rest of the list.
import { CustomExerciseID } from "@topset/schema/ids.ts";
import { AddExerciseOutput } from "@topset/schema/mcp/writeProgram.ts";
import type { AddExerciseInput } from "@topset/schema/mcp/writeProgram.ts";
import type { z } from "zod";
import { customExercises } from "../db/customExercises.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById, searchCatalog, unknownExercise } from "./catalog.ts";
import type { CatalogRow } from "./catalog.ts";
import { recordChange } from "./changes.ts";
import { listCustomExercises } from "./customExercises.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { newId } from "./ids.ts";
import { writeMeta } from "./rows.ts";
import { lintFields } from "./voiceLint.ts";
import { guardedWrite } from "./writeGuard.ts";

type Input = z.output<typeof AddExerciseInput>;
type Output = z.input<typeof AddExerciseOutput>;

/** The catalog lift whose drawing the new one borrows: the one named, else the same pattern and main implement, else the same pattern. */
export function drawingSource(
  input: Pick<Input, "like_exercise_id" | "movement_pattern" | "equipment">,
): CatalogRow | undefined {
  if (input.like_exercise_id !== undefined) {
    return exerciseById(input.like_exercise_id);
  }
  const [main] = input.equipment;
  const pattern = searchCatalog({ movementPattern: input.movement_pattern });
  return pattern.find((row) => row.equipment[0] === main) ?? pattern[0];
}

/** Lower-cased names and aliases, for spotting the same lift under the same name. */
function namesOf(row: { readonly name: string; readonly aliases: readonly string[] }): Set<string> {
  return new Set([row.name, ...row.aliases].map((name) => name.trim().toLowerCase()));
}

const shares = (a: Set<string>, b: Set<string>) => [...a].some((name) => b.has(name));

/** The lift already in the catalog under one of these names: the AI should use its id instead. */
function inCatalog(input: Input): Failure | null {
  const wanted = namesOf(input);
  const found = searchCatalog({ query: input.name }).find((row) => shares(wanted, namesOf(row)));
  return found === undefined
    ? null
    : failure("invalid_input", {
        message: `The catalog already has ${found.name} as ${found.id}.`,
        fix: `Use exercise id ${found.id} in the program instead of adding it.`,
      });
}

/** A catalog lift that uses this drawing, for the reply's drawing_from. */
function drawingNamed(icon: CatalogRow["icon"]): string {
  return searchCatalog({}).find((row) => row.icon === icon)?.name ?? icon;
}

/**
 * Already the lifter's own exercise under the same name: nothing to add. Runs inside the guarded write, so a
 * retry with the same idempotency key gets the first result, not this.
 */
async function alreadyOwn(deps: Deps, caller: Caller, input: Input): Promise<Output | null> {
  const wanted = namesOf(input);
  const own = (await listCustomExercises(deps, caller)).find((row) => shares(wanted, namesOf(row)));
  if (own !== undefined) {
    return {
      status: "saved",
      change_id: null,
      app_link: null,
      message: `Already in the lifter's own exercises as ${own.id}, so nothing was added. Use that id in programs.`,
      warnings: [],
      exercise: { id: own.id, name: own.name, drawing_from: drawingNamed(own.icon) },
    };
  }
  return null;
}

export async function addExercise(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const lint = lintFields({ reason: input.reason, name: input.name });
  if (lint !== null) {
    return lint;
  }
  const catalogMatch = inCatalog(input);
  if (catalogMatch !== null) {
    return catalogMatch;
  }
  const source = drawingSource(input);
  if (source === undefined) {
    return unknownExercise(input.like_exercise_id ?? input.movement_pattern);
  }
  const request = { output: AddExerciseOutput, tool: "add_exercise", idempotencyKey: input.idempotency_key, input };
  return guardedWrite(deps, caller, {
    ...request,
    run: async ({ tx, now }): Promise<Output | Failure> => {
      const own = await alreadyOwn(deps, caller, input);
      if (own !== null) {
        return own;
      }
      const id = newId("cx", CustomExerciseID);
      await tx.insert(customExercises).values({
        id,
        ...writeMeta(caller, now),
        name: input.name,
        aliases: input.aliases,
        movementPattern: input.movement_pattern,
        primaryMuscles: input.primary_muscles,
        secondaryMuscles: input.secondary_muscles,
        equipment: input.equipment,
        loadingType: input.loading_type,
        mechanic: input.mechanic,
        laterality: input.laterality,
        tracking: input.tracking,
        icon: source.icon,
        equipmentBadge: source.equipment_badge,
      });
      const changeId = await recordChange(
        { tx, caller, now },
        {
          action: "exercise.added",
          entity: { type: "exercise", id },
          summary: `${caller.actor.name} added ${input.name}`.slice(0, 120),
          reason: input.reason,
          after: { exercise_id: id },
          undoable: false,
        },
      );
      return {
        status: "saved",
        change_id: changeId,
        app_link: null,
        message: `Saved as the lifter's own exercise. Use ${id} in programs; it shows in the app's exercise list on the next sync.`,
        warnings: [],
        exercise: { id, name: input.name, drawing_from: source.name },
      };
    },
  });
}
