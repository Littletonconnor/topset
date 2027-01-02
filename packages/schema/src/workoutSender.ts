// Who sent a workout link, so whoever opened it can ask them to be friends.
import { z } from "zod";
import { FriendOfFriend } from "./findPeople.ts";

/** For "Ask Sam to be friends?": as little as the link's page shows. */
export const WorkoutSender = z.object({
  first_name: z.string(),
  standing: FriendOfFriend.shape.standing,
});

export type WorkoutSender = z.infer<typeof WorkoutSender>;
