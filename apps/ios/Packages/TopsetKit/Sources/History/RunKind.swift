/// What Runs and walks shows: both, or one of them.
nonisolated enum RunKind: String, CaseIterable, Hashable, Sendable {
    case all, runs, walks

    func includes(walk: Bool) -> Bool {
        switch self {
        case .all: true
        case .runs: !walk
        case .walks: walk
        }
    }
}
