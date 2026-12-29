// The tools that choose who gets what, bound to their contracts. calls.ts checks the scope and
// parses the input; each handler is one service call.
import * as people from "@topset/schema/mcp/developerPeople.ts";
import * as free from "@topset/schema/mcp/freeAccess.ts";
import { listPeople, savePeople } from "../services/developerPeople.ts";
import { listFeatures, setFeature } from "../services/features.ts";
import { listFreeAccess, setFreeAccess } from "../services/developerFreeAccess.ts";
import { bind } from "./calls.ts";
import type { BoundTool } from "./calls.ts";

export const DEVELOPER_PEOPLE_TOOLS: readonly BoundTool[] = [
  bind(
    { name: "list_people", input: people.ListPeopleInput, output: people.ListPeopleOutput },
    async ({ deps, caller }, input) => listPeople(deps, caller, input),
  ),
  bind(
    { name: "save_people", input: people.SavePeopleInput, output: people.SavePeopleOutput },
    async ({ deps, caller }, input) => savePeople(deps, caller, input),
  ),
  bind(
    { name: "list_features", input: people.ListFeaturesInput, output: people.ListFeaturesOutput },
    async ({ deps, caller }) => listFeatures(deps, caller),
  ),
  bind(
    { name: "set_feature", input: people.SetFeatureInput, output: people.SetFeatureOutput },
    async ({ deps, caller }, input) => setFeature(deps, caller, input),
  ),
  bind(
    { name: "list_free_access", input: free.ListFreeAccessInput, output: free.ListFreeAccessOutput },
    async ({ deps, caller }) => listFreeAccess(deps, caller),
  ),
  bind(
    { name: "set_free_access", input: free.SetFreeAccessInput, output: free.SetFreeAccessOutput },
    async ({ deps, caller }, input) => setFreeAccess(deps, caller, input),
  ),
];
