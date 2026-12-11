/// How a new program begins: built by the lifter, or asked of their AI.
/// Onboarding's last step can pick one, so `AppFeature` can open it too.
public enum ProgramStart: String, Identifiable, Sendable {
    case build
    case ask

    public var id: String { rawValue }
}
