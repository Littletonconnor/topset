import SwiftUI

/// One of a few big choices, as the lifter it makes you: the exercise in the
/// landscape, what the choice is over the sky, and a ring and a check once
/// it's picked. At the largest text sizes the picture goes and it reads as a
/// plain row.
public struct SceneChoice: View {
    private let exerciseID: String
    private let title: String
    private let detail: String
    private let light: TrailLight
    private let isSelected: Bool
    private let action: () -> Void

    static let height: CGFloat = 118

    public init(
        _ title: String, detail: String, exerciseID: String, isSelected: Bool, light: TrailLight = .init(at: .now),
        action: @escaping () -> Void
    ) {
        self.exerciseID = exerciseID
        self.title = title
        self.detail = detail
        self.light = light
        self.isSelected = isSelected
        self.action = action
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    public var body: some View {
        if typeSize.isAccessibilitySize {
            ChoiceRow(title, detail: detail, isSelected: isSelected, action: action)
                .padding(Space.s4)
                .cardSurface()
        } else {
            Button(action: action) {
                // The corner is the check's, so the sun stands between the words and the lifter.
                LiftScene(exerciseID, light: light, across: 0.76, sunAcross: 0.58)
                    .frame(height: Self.height)
                    .overlay(alignment: .topLeading) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: title).font(.topsetTitle3)
                            Text(verbatim: detail).font(.topsetFootnote)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(light.ink)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: 180, alignment: .leading)
                        .padding(Space.s4)
                    }
                    .pickedRing(isSelected)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }
}

extension View {
    /// Rounds a picture that taps, and rings and checks it once picked.
    func pickedRing(_ isPicked: Bool) -> some View {
        clipShape(.rect(cornerRadius: Radius.xl))
            .overlay {
                if isPicked { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accent, lineWidth: 3) }
            }
            .overlay(alignment: .topTrailing) {
                if isPicked {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.topsetTitle3)
                        .foregroundStyle(Palette.onAccent, Palette.accent)
                        .inFixedShape()
                        .padding(Space.s2)
                }
            }
            .contentShape(.rect(cornerRadius: Radius.xl))
    }
}

#Preview {
    VStack {
        SceneChoice(
            "Strength", detail: "Lift heavier on the big compound lifts", exerciseID: "deadlift", isSelected: true
        ) {}
        SceneChoice(
            "Muscle", detail: "Build muscle with more hard sets", exerciseID: "dumbbell-curl", isSelected: false
        ) {}
    }
    .padding()
    .background(Palette.bg)
}
