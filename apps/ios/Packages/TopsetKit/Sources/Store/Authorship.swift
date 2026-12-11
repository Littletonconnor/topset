import Contracts

/// Who writes a program version, and on whose behalf: the lifter, or an AI
/// whose draft the lifter accepted.
struct Authorship: Sendable {
    var name: String
    var reason: String?
    var proposalID: String?
    /// The id the server gave an AI's new program, so both name the same one.
    var programID: String?
    var editedByUser = false
    /// The version is an AI's draft the lifter accepted.
    var accepted = false

    /// The lifter, by hand.
    static let you = Authorship(name: Actor.you.name)
    /// The lifter's own edits to a draft they accepted.
    static let youEditing = Authorship(name: Actor.you.name, editedByUser: true)

    /// " · you accepted" or " · edited and accepted" for an accepted draft; nothing otherwise.
    func decision(accepted: Bool) -> String {
        guard accepted else { return "" }
        return editedByUser ? " · edited and accepted" : " · you accepted"
    }
}

/// The plan a new version holds, the week it starts from (nil for this week)
/// and, when not the generated diff sentence, its one-line summary.
struct VersionDraft: Sendable {
    var plan: ProgramSpec
    var fromWeek: Int?
    var summary: String?
}
