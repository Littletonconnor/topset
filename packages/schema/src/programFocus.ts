// The muscles a block brings up: the fit check looks for their weekly sets
// and their place in each day, and Build it for me gives them both.
import { z } from "zod";
import { Muscle } from "./vocab.ts";

export const ProgramFocus = z
  .array(Muscle)
  .max(2)
  .default([])
  .describe(
    "Up to two muscles the lifter asked to bring up this block, such as side_delts. Give each about 4 more weekly sets than the rest and put its lift first or second in its days; validate_program's fit checks both.",
  );
