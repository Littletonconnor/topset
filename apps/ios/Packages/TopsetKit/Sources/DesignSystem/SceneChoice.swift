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
    private let isShort: Bool
    private let slope: TrailSlope?
    private let action: () -> Void

    nonisolated static let height: CGFloat = 118
    /// On a page that asks something else under the choices, which has to be in view too.
    nonisolated static let shortHeight: CGFloat = 92
    /// How far down the words may reach: over open sky, never the dark ground.
    nonisolated static let land = 0.82
    /// The same over a trail, whose high end may be under the words.
    nonisolated static let slopeLand = 0.66

    /// How tall a choice is, so words of this height end above the ground.
    nonisolated static func height(words: CGFloat, isShort: Bool, land: Double = SceneChoice.land) -> CGFloat {
        max(isShort ? shortHeight : height, (words / land).rounded(.up))
    }

    /// - Parameter slope: puts the lifter on a trail that goes up, stays level or comes down.
    public init(
        _ title: String, detail: String, exerciseID: String, isSelected: Bool, isShort: Bool = false,
        slope: TrailSlope? = nil,
        light: TrailLight = .init(at: .now),
        action: @escaping () -> Void
    ) {
        self.exerciseID = exerciseID
        self.title = title
        self.detail = detail
        self.light = light
        self.isSelected = isSelected
        self.isShort = isShort
        self.slope = slope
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
                InTheSky(height: { [isShort, land = slope == nil ? Self.land : Self.slopeLand] in
                    Self.height(words: $0, isShort: isShort, land: land)
                }) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: title).font(.topsetTitle3)
                        Text(verbatim: detail).font(.topsetFootnote)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(light.ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: 180, alignment: .leading)
                    .padding(.horizontal, Space.s4)
                    .padding(.top, isShort ? Space.s3 : Space.s4)
                }
                .background { scene }
                .pickedRing(isSelected)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }
}

extension SceneChoice {
    @ViewBuilder
    private var scene: some View {
        if let slope {
            SlopeScene(exerciseID, slope: slope, light: light)
        } else {
            LiftScene(exerciseID, light: light, across: 0.76, leading: .openSky)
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
            "Muscle", detail: "Build muscle with more sets", exerciseID: "dumbbell-curl", isSelected: false
        ) {}
    }
    .padding()
    .background(Palette.bg)
}
