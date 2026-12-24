// The part of the coach's read that looks at the program rather than the log:
// a job no lift in it does. Ported from packages/training/src/coachGaps.ts.

extension CoachRead {
    /// Turned down for this many jobs, the lifter likes the program as it is.
    static let gapsTurnedDown = 2

    /// Jobs no lift does, for the muscles to bring up or for the rest. A new lift needs weeks left to pay off.
    func gaps(focused: Bool) -> [CoachAnswer] {
        guard input.goal == .muscle, input.weeksLeft > 0,
            input.declined.count(where: { $0.hasPrefix("gap:") }) < Self.gapsTurnedDown
        else { return [] }
        // A muscle nothing trains at all is its own answer.
        let taken = Set(input.waiting + input.missed.compactMap(\.group))
        return input.gaps.filter { !taken.contains($0.group) && input.focus.contains($0.group) == focused }.map { job in
            var answer = CoachAnswer(kind: .gap, key: "gap:\(job.rawValue)")
            answer.job = job
            answer.group = job.group
            return answer
        }
    }
}
