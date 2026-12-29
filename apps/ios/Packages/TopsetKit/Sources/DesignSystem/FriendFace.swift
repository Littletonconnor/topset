import SwiftUI

/// A person on the Friends screens and in History: their photo while they show it to
/// friends, and until then their initial on a grey circle. Someone in the same
/// challenge who isn't a friend shows an initial.
public struct FriendFace: View {
    @Environment(\.friendPhotos) private var photos
    private let id: String
    private let name: String
    private let me: Bool
    private let size: CGFloat
    private let color: PlateColor?

    /// - Parameters:
    ///   - id: their athlete id.
    ///   - color: their colour on the bar and the trail: a ring round the photo, and the initial's own circle.
    ///     Black takes a grey ring, or it is lost on a dark card.
    public init(id: String, name: String, me: Bool = false, size: CGFloat = 40, color: PlateColor? = nil) {
        self.id = id
        self.name = name
        self.me = me
        self.size = size
        self.color = color
    }

    public var body: some View {
        picture.overlay {
            if let color {
                Circle().strokeBorder(color == .black ? Palette.ink3 : color.fill, lineWidth: max(2, size / 14))
            }
        }
    }

    /// The initial on a face: "A".
    public static func initial(_ name: String) -> String {
        name.first.map { String($0).uppercased() } ?? "?"
    }

    @ViewBuilder
    private var picture: some View {
        if me {
            ProfileAvatar(size: size) { initial }
        } else if let photo = photos[id] {
            photo.resizable().scaledToFill().frame(width: size, height: size).clipShape(.circle)
                .accessibilityHidden(true)
        } else {
            initial
        }
    }

    private var initial: some View {
        Text(verbatim: Self.initial(name))
            .font(size < 32 ? .topsetLabel : .topsetHeadline)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .foregroundStyle(color?.ink ?? Palette.ink)
            .frame(width: size, height: size)
            .background(color?.fill ?? Palette.fillControlStrong, in: .circle)
            .accessibilityHidden(true)
    }
}
