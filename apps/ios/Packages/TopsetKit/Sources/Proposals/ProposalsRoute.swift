/// Where the review screen asks to go. Features never import each other, so
/// Proposals names a destination and `AppFeature` decides what opens.
public enum ProposalsRoute: Equatable, Sendable {
    /// The draft in the plan editor, to change before accepting.
    case edit(proposalID: String)
}
