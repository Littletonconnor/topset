/// How a new program begins: a ready-made one from a few questions or picked from
/// the shelves, built by the lifter, or asked of their AI. Building can start
/// from their last 4 weeks or a program they've had. `AppFeature` can open it
/// too, for Today.
public enum ProgramStart: String, Identifiable, Sendable {
    /// Find my program: a few questions, then a ready-made program fitted to the lifter, no AI.
    case forMe
    /// Every ready-made program, on shelves, for a lifter who would rather look around.
    case readyMade
    case build
    /// A copy of one program, from that program's page.
    case copy
    case ask
    /// A coach's program, pasted or in a photo, for their AI to write into Topset.
    case coachProgram

    public var id: String { rawValue }
}
