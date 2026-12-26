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
                LiftScene(exerciseID, light: TrailLight(at: skyTime ?? .now), across: 0.6)
                    .frame(height: 104)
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
}

#Preview {
    HStack(alignment: .top, spacing: Space.s3) {
        SceneTile("Outdoor walk", detail: "Distance from GPS", exerciseID: "walk", isLast: true) {}
        SceneTile("Spin class", detail: "Time and heart rate", exerciseID: "spin-bike") {}
    }
    .padding()
    .background(Palette.bg)
}
