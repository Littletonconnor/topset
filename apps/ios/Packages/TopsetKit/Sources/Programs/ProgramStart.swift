/// How a new program begins: built by the lifter, copied from one they've
/// had, or asked of their AI. Onboarding's last step can pick one, so
/// `AppFeature` can open it too.
public enum ProgramStart: String, Identifiable, Sendable {
    case build
    case copy
    case ask

    public var id: String { rawValue }
}
