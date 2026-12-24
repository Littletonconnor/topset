// Which of the recordings in Apple Health are cardio the lifter already has
// in Topset: tracked here, typed in afterwards, or logged by their AI, which
// knows the day and rarely the time.

/// One recording that is a workout already here.
public struct RunClaim: Sendable, Equatable {
    /// Which of the lifter's own.
    public var own: Int
    /// Which of the recordings.
    public var recording: Int
    /// True when they were matched by day, so the recording knows the real start.
    public var knowsStart: Bool

    public init(own: Int, recording: Int, knowsStart: Bool) {
        self.own = own
        self.recording = recording
        self.knowsStart = knowsStart
    }
}

extension RunMatch {
    /// Lengths this close can be one class: "40 minutes" and the 48 a watch ran for.
    static let looseSecondsShare = 0.75
    /// Distances this close can be one run: a treadmill and a wrist disagree.
    static let looseMetresShare = 0.8

    /// Pairs recordings with the lifter's own cardio. Those under way at the
    /// same time come first. Then each loose one takes the recording of its
    /// kind and day nearest its length, one each, so two classes in a day stay
    /// two. Last, a second app's copy of a recording just taken goes with it.
    public static func claims(own: [RunRecording], recordings: [RunRecording]) -> [RunClaim] {
        var own = own
        var claims: [RunClaim] = []
        var open = Array(recordings.indices)
        func takeSameTime() {
            open.removeAll { index in
                let match = own.firstIndex { mine in
                    (!mine.isLoose || alike(mine, recordings[index])) && same(mine, recordings[index])
                }
                guard let match else { return false }
                claims.append(RunClaim(own: match, recording: index, knowsStart: false))
                return true
            }
        }
        takeSameTime()
        let settled = Set(claims.map(\.own))
        let waiting = own.indices.filter { own[$0].isLoose && !settled.contains($0) }
        for pair in pairs(waiting, open, own: own, recordings: recordings) {
            let recording = recordings[pair.recording]
            claims.append(RunClaim(own: pair.own, recording: pair.recording, knowsStart: true))
            open.removeAll { $0 == pair.recording }
            own[pair.own].start = recording.start
            own[pair.own].isLoose = false
            if own[pair.own].seconds <= 0 { own[pair.own].seconds = recording.seconds }
            if own[pair.own].metres <= 0 { own[pair.own].metres = recording.metres }
        }
        takeSameTime()
        return claims
    }

    /// Each loose one with at most one recording, nearest in length first.
    private static func pairs(
        _ waiting: [Int], _ open: [Int], own: [RunRecording], recordings: [RunRecording]
    ) -> [(own: Int, recording: Int)] {
        let possible = waiting.flatMap { mine in
            open.filter { couldBe(own[mine], recordings[$0]) }.map { (own: mine, recording: $0) }
        }
        let nearest = possible.sorted { first, second in
            let one = abs(own[first.own].seconds - recordings[first.recording].seconds)
            let two = abs(own[second.own].seconds - recordings[second.recording].seconds)
            return one == two ? recordings[first.recording].start < recordings[second.recording].start : one < two
        }
        var result: [(own: Int, recording: Int)] = []
        for pair in nearest where !result.contains(where: { $0.own == pair.own || $0.recording == pair.recording }) {
            result.append(pair)
        }
        return result
    }

    /// The same kind on the same day, with no length or distance that says otherwise.
    private static func couldBe(_ loose: RunRecording, _ recording: RunRecording) -> Bool {
        loose.day == recording.day && alike(loose, recording)
            && near(loose.seconds, recording.seconds, share: looseSecondsShare)
            && near(loose.metres, recording.metres, share: looseMetresShare)
    }

    /// True when either is unknown.
    private static func near(_ first: Double, _ second: Double, share: Double) -> Bool {
        guard first > 0, second > 0 else { return true }
        return min(first, second) / max(first, second) >= share
    }

    /// The same kind of cardio, however two apps name it: a hike is a walk, and
    /// a class can be HIIT in one and mixed cardio in the other.
    private static func alike(_ first: RunRecording, _ second: RunRecording) -> Bool {
        guard let one = first.kind, let two = second.kind else { return false }
        return broad(one) == broad(two)
    }

    private static func broad(_ kind: CardioKind) -> CardioKind {
        switch kind {
        case .hiking: .walking
        case .intervals, .dance, .boxing: .other
        default: kind
        }
    }
}
