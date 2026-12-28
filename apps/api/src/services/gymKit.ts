// What a saved gym really has: the rules in @topset/training/gymGear.ts, read
// against the full equipment list.
import equipmentFile from "@topset/catalog/equipment.json" with { type: "json" };
import { Equipment } from "@topset/schema/equipment.ts";
import { fullGear, missingGear } from "@topset/training/gymGear.ts";
import { z } from "zod";

const Item = z.object({
  id: Equipment,
  asked: z.boolean().optional(),
  with: Equipment.optional(),
  rare: z.boolean().optional(),
  home: z.boolean().optional(),
});

const ITEMS = z
  .array(z.object({ items: z.array(Item) }))
  .parse(equipmentFile.sections)
  .flatMap((section) => section.items);

/**
 * The gym's equipment in full. The app's equipment list always saves
 * "bodyweight" with what was picked, so that list stands as it is. All ten
 * first answers, as every gym starts, are everything on the list.
 */
export const fullKit = (equipment: readonly Equipment[]): readonly Equipment[] =>
  z.array(Equipment).parse(fullGear(equipment, ITEMS));

/** Whether a gym with this equipment can do the exercise: it has everything the lift needs. */
export const gymCanLoad = (
  row: { readonly equipment: readonly Equipment[] },
  equipment: readonly Equipment[],
): boolean => missingGear(row.equipment, new Set(equipment)).length === 0;
