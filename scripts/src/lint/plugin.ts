// Topset's own lint rules, loaded by oxlint.config.ts through jsPlugins. Each rule has a test beside it.
import { contractInSchema } from "./contractInSchema.ts";
import { noAmbientTime } from "./noAmbientTime.ts";
import { noCatchAllNames } from "./noCatchAllNames.ts";
import { poundsOnly } from "./poundsOnly.ts";
import { serviceCaller } from "./serviceCaller.ts";

const plugin = {
  meta: { name: "topset" },
  rules: {
    "contract-in-schema": contractInSchema,
    "no-ambient-time": noAmbientTime,
    "no-catch-all-names": noCatchAllNames,
    "pounds-only": poundsOnly,
    "service-caller": serviceCaller,
  },
};

export default plugin;
