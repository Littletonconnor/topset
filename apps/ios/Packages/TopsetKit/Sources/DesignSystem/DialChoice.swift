import SwiftUI

/// One way a lifter's weight could go, as their own scale: the hand is at the
/// weight now, and the blue band runs to where this choice takes it. At the
/// largest text sizes the scale goes and it reads as a plain row.
public struct DialChoice: View {
    private let title: String
    private let detail: String
    private let now: Double?
    private let end: Double?
    private let isSelected: Bool
    private let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private static let height: CGFloat = 140

    /// - Parameters:
    ///   - now: the weight in the lifter's unit; nil before a first weigh-in.
    ///   - end: the weight this choice ends at.
    public init(
        _ title: String, detail: String, now: Double?, end: Double?, isSelected: Bool, action: @escaping () -> Void
    ) {
        self.title = title
        self.detail = detail
        self.now = now
        self.end = end
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        if typeSize.isAccessibilitySize {
            ChoiceRow(title, detail: detail, isSelected: isSelected, action: action)
                .padding(Space.s4)
                .cardSurface()
        } else {
            Button(action: action) {
                PictureCard(height: Self.height, aside: WeightDial.aside) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: title).font(.topsetTitle3).foregroundStyle(Palette.ink)
                        Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                } picture: {
                    WeightDial(now: now, from: end)
                }
                .pickedRing(isSelected)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }
}

#Preview {
    VStack(spacing: Space.s3) {
        DialChoice(
            "Gain slowly", detail: "The best way to build muscle.", now: 180, end: 186,
            isSelected: true
        ) {}
        DialChoice(
            "Hold steady", detail: "Stay where you are. Muscle still grows, more slowly.", now: 180, end: 180,
            isSelected: false
        ) {}
        DialChoice(
            "Lose fat", detail: "Slowly, so you keep your muscle.", now: 180, end: 168, isSelected: false
        ) {}
    }
    .padding()
    .background(Palette.bg)
}
