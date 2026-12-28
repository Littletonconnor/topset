// The text of "Bring in a coach's program": the lifter's own AI reads the
// pasted words or the photo, and Topset gets the program as its writer wrote it.

/** The prompt, with the program under it when the lifter pasted one. */
export function bringInProgram(pasted: string | undefined): string {
  const program = pasted?.trim() ?? "";
  const where = program === "" ? "I'll paste it or attach a photo here" : "It's at the end of this message";
  const steps = `Bring my coach's program into Topset. ${where}.

1. Read all of it before you do anything: every day, lift, set, rep and note, and what changes from week to week. If the program isn't here yet, ask me for it.
2. Ask me once, in one message, about any line you can't read and anything missing, such as how many weeks it runs, which days I train, or the max its percents are of. Don't guess a number.
3. Read get_athlete. Then look up every lift in one search_exercises call with names. Use add_exercise for a lift that isn't there.
4. Write it as my coach did: same lifts, order, sets, reps and effort. Put sets at different weights in by_set on one lift, weeks that differ in by_week, phases that change the lifts or days in later_phases, and tempo and cues in note. Leave cardio out.
5. Check it with validate_program and as_written true. Fix errors without changing the training.
6. Send it with propose_program, as_written true, and a reason I'll read on my phone.

Then tell me what you changed or left out, and which lifts you weren't sure of. Tell me to review it in the Topset app; nothing changes until I accept it. Offer changes only after that.`;
  return program === "" ? steps : `${steps}\n\nThe program:\n${program}`;
}
