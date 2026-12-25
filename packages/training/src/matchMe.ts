// Match me: someone calls a bodyweight set they have just done, and everyone
// else matches it within two days or takes a letter. The set is turned into
// the same share of each person's own best, so a beginner can beat anyone. The
// call moves round in order; not calling in two days costs a letter too. Spell LIFT and
// you're out. The last one in wins, or at the end the fewest letters.

/** The letters in LIFT. */
export const LETTERS = 4;
/** How long there is to call a set, and to answer one. */
export const ANSWER_MS = 48 * 3_600_000;

/** A best to go by for someone who hasn't logged the move: reps, or seconds for a hold. */
export const MATCH_MOVES = {
  "push-up": { timed: false, usual: 12 },
  "bodyweight-squat": { timed: false, usual: 25 },
  plank: { timed: true, usual: 45 },
  "wall-sit": { timed: true, usual: 40 },
} as const;

export type MatchMove = keyof typeof MATCH_MOVES;

export const isMatchMove = (id: string): id is MatchMove => Object.hasOwn(MATCH_MOVES, id);

/** What a call comes to for someone: the same share of their best, in whole reps or 5 seconds. */
export function matchTarget(move: MatchMove, share: number, best: number): number {
  const step = MATCH_MOVES[move].timed ? 5 : 1;
  return Math.max(step, Math.round((Math.min(1, share) * best) / step) * step);
}

export interface Player {
  readonly id: string;
  /** ISO instants. */
  readonly joined_at: string;
  readonly left_at: string | null;
}

export interface Play {
  readonly by: string;
  readonly kind: "call" | "match" | "letter";
  readonly at: string;
}

export interface MatchState {
  /** Letters each has taken, by id. */
  readonly letters: ReadonlyMap<string, number>;
  /** Whose call it is, or was. */
  readonly caller: string;
  /** Counts up with each call due, so an answer always names the round it is for. */
  readonly round: number;
  /** The call being answered; null while it is waited for. */
  readonly call: Play | null;
  /** What each has answered this round, by id. */
  readonly answers: ReadonlyMap<string, "match" | "letter">;
  /** When the call or the answers are due; null once it is over. */
  readonly due_at: string | null;
  /** When only one was left; null while it goes on. */
  readonly over_at: string | null;
}

const later = (at: string, ms: number) => new Date(Date.parse(at) + ms).toISOString();

/** Plays the whole thing through from its first call. */
class Round {
  readonly letters = new Map<string, number>();
  answers = new Map<string, "match" | "letter">();
  number = 1;
  private readonly players: readonly Player[];
  private readonly plays: readonly Play[];

  constructor(players: readonly Player[], plays: readonly Play[]) {
    this.players = players;
    this.plays = plays;
    for (const { id } of players) {
      this.letters.set(id, 0);
    }
  }

  /** Who is still in it at a moment, in the order they joined. */
  inAt(at: string): string[] {
    return this.players
      .filter((p) => p.joined_at <= at && (p.left_at === null || p.left_at > at))
      .filter((p) => (this.letters.get(p.id) ?? 0) < LETTERS)
      .map((p) => p.id);
  }

  /** Whoever calls after `id`, skipping anyone out of it. */
  after(id: string, at: string): string {
    const order = this.players.map((p) => p.id);
    const place = order.indexOf(id);
    const here = new Set(this.inAt(at));
    return [...order.slice(place + 1), ...order.slice(0, place + 1)].find((each) => here.has(each)) ?? id;
  }

  letter(id: string): void {
    this.letters.set(id, (this.letters.get(id) ?? 0) + 1);
  }

  /** A letter for whoever let their call go by, and when it did; null while they still have time. */
  uncalled(caller: string, due: string, now: string): string | null {
    if (now <= due) {
      return null;
    }
    this.letter(caller);
    return due;
  }

  play(by: string, kinds: readonly Play["kind"][], span: { from: string; to: string }): Play | null {
    const found = this.plays.find((p) => p.by === by && kinds.includes(p.kind) && p.at >= span.from && p.at <= span.to);
    return found ?? null;
  }

  /** Takes one person's answer, and says when they gave it; null without one. */
  private answer(id: string, span: { from: string; to: string }): string | null {
    const answer = this.play(id, ["match", "letter"], span);
    if (answer === null || answer.kind === "call") {
      return null;
    }
    this.answers.set(id, answer.kind);
    if (answer.kind === "letter") {
      this.letter(id);
    }
    return answer.at;
  }

  /** Takes everyone's answers to a call, and says when the round was settled; null while someone still owes one. */
  settle(call: Play, now: string): string | null {
    const due = later(call.at, ANSWER_MS);
    const others = this.inAt(call.at).filter((each) => each !== call.by);
    const answered = others.map((id) => this.answer(id, { from: call.at, to: due }));
    if (answered.includes(null) && now <= due) {
      return null;
    }
    for (const id of others.filter((_, i) => answered[i] === null)) {
      this.letter(id);
    }
    return (
      answered
        .map((at) => at ?? due)
        .toSorted()
        .at(-1) ?? call.at
    );
  }
}

/**
 * Where a game stands.
 *
 * @param players everyone who has been in it, in the order they joined.
 * @param plays every call and answer, oldest first.
 * @param span when the first call was due from, and now, or its end once that has passed.
 */
export function matchNow(
  players: readonly Player[],
  plays: readonly Play[],
  span: { from: string; now: string },
): MatchState {
  const round = new Round(players, plays);
  const state = (caller: string, more: Partial<MatchState>): MatchState => ({
    letters: round.letters,
    caller,
    round: round.number,
    call: null,
    answers: round.answers,
    due_at: null,
    over_at: null,
    ...more,
  });
  let clock = span.from;
  let caller = players[0]?.id ?? "";
  for (;;) {
    if (round.inAt(clock).length < 2) {
      return state(caller, { over_at: clock });
    }
    if (!round.inAt(clock).includes(caller)) {
      caller = round.after(caller, clock);
    }
    const due = later(clock, ANSWER_MS);
    const call = round.play(caller, ["call"], { from: clock, to: due });
    const settled = call === null ? round.uncalled(caller, due, span.now) : round.settle(call, span.now);
    if (settled === null) {
      return state(caller, { call, due_at: call === null ? due : later(call.at, ANSWER_MS) });
    }
    clock = settled;
    if (round.inAt(clock).length < 2) {
      return state(caller, { over_at: clock });
    }
    caller = round.after(caller, clock);
    round.number += 1;
    round.answers = new Map();
  }
}
