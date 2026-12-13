// Topset's own lint rules, loaded by oxlint.config.ts through jsPlugins. Each rule has a test beside it.
import { caughtErrors } from "./caughtErrors.ts";
import { contractInSchema } from "./contractInSchema.ts";
import { logShape } from "./logShape.ts";
import { noAmbientTime } from "./noAmbientTime.ts";
import { noCatchAllNames } from "./noCatchAllNames.ts";
import { serviceCaller } from "./serviceCaller.ts";
import { weightUnitFromSetting } from "./weightUnitFromSetting.ts";

const plugin = {
  meta: { name: "topset" },
  rules: {
    "caught-errors": caughtErrors,
    "contract-in-schema": contractInSchema,
    "log-shape": logShape,
    "no-ambient-time": noAmbientTime,
    "no-catch-all-names": noCatchAllNames,
    "service-caller": serviceCaller,
    "weight-unit-from-setting": weightUnitFromSetting,
  },
};

export default plugin;
