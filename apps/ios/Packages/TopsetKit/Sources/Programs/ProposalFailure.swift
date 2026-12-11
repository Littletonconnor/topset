import Store

/// What to tell the lifter when a draft can't be accepted.
enum ProposalFailure {
    static func text(_ error: ProgramBookError) -> String {
        switch error {
        case .notPending: "This draft was already decided, withdrawn or has expired."
        case .noProgram: "This change is for a program that isn't active on this phone."
        case .doesNotApply: "This change is for an older version of your program. Ask your AI for a fresh one."
        }
    }
}
