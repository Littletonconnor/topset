// The calendar of running clubs: month edges and when an unanswered invite lapses.
import { addDays } from "@topset/training/weeks.ts";

export const monthStart = (month: string) => `${month}-01`;
export const monthEnd = (month: string) => addDays(monthStart(addDays(`${month}-28`, 7).slice(0, 7)), -1);
export const monthBefore = (month: string) => addDays(monthStart(month), -1).slice(0, 7);
const monthAfter = (month: string) => addDays(monthEnd(month), 1).slice(0, 7);

/** An invite not answered ends with the month after next. */
export const inviteEndsOn = (invitedOn: string) => monthEnd(monthAfter(monthAfter(invitedOn.slice(0, 7))));

/** An invite left unanswered past its last day: it counts as nobody, may be sent again, and can't be accepted. */
export const inviteLapsed = (member: { state: string; invitedOn: string | null }, today: string) =>
  member.state === "invited" && member.invitedOn !== null && today > inviteEndsOn(member.invitedOn);
