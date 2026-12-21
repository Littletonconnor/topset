import SwiftUI

/// A full-width capsule in one meaning colour, as Apple's Workout app colours
/// its controls so their state reads mid-stride: Pause in the system yellow,
/// End in red. A tinted fill under ink of the same colour, never blue, so the
/// screen's one blue action stays the only one.
public struct TintedButton: View {
    @Environment(\.gymSized) private var gymSized
    private let title: LocalizedStringKey
    private let systemImage: String
    private let tint: Color
    private let role: ButtonRole?
    private let action: () -> Void

    public init(
        _ title: LocalizedStringKey, systemImage: String, tint: Color, role: ButtonRole? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.role = role
        self.action = action
    }

    public var body: some View {
        Button(role: role, action: action) {
            HStack(spacing: Space.s2) {
                Image(systemName: systemImage).fontWeight(.bold)
                Text(title)
            }
            .font(.topsetHeadline)
            .foregroundStyle(tint)
            .padding(.horizontal, Space.s4)
            .frame(maxWidth: .infinity, minHeight: gymSized ? HitTarget.gym : HitTarget.button)
            .background(tint.opacity(0.2), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }
}
