import SwiftUI

/// Something to start, half a page wide: the lifter doing it in the
/// landscape, what it is, and one line on it. Two sit side by side.
public struct SceneTile: View {
    private let exerciseID: String
    private let title: String
    private let detail: String
    private let isLast: Bool
    private let action: () -> Void
    @Environment(\.skyTime) private var skyTime

    /// - Parameter isLast: outlined, as the one chosen last time.
    public init(
        _ title: String, detail: String, exerciseID: String, isLast: Bool = false, action: @escaping () -> Void
    ) {
        self.exerciseID = exerciseID
        self.title = title
        self.detail = detail
        self.isLast = isLast
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                picture(TrailLight(at: skyTime ?? .now)).frame(height: CardioKit.drawn.height)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(Space.s3)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            .overlay {
                if isLast { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accent, lineWidth: 2) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isLast ? .isSelected : [])
    }

    /// What it is done on, where that says more than the lifter doing it.
    @ViewBuilder
    private func picture(_ light: TrailLight) -> some View {
        if let kind = CardioKit.Kind(exerciseID: exerciseID) {
            CardioKit(kind: kind, light: light)
        } else {
            LiftScene(exerciseID, light: light, across: 0.6)
        }
    }
}

#Preview {
    HStack(alignment: .top, spacing: Space.s3) {
        SceneTile("Outdoor walk", detail: "Distance from GPS", exerciseID: "walk", isLast: true) {}
        SceneTile("Spin class", detail: "Time and heart rate", exerciseID: "spin-bike") {}
    }
    .padding()
    .background(Palette.bg)
}
