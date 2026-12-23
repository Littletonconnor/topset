import SwiftUI

#if canImport(UIKit)
    import UIKit
#endif

extension EnvironmentValues {
    /// The lifter's own photo, set once at the app's root from You › Account.
    /// Nil until they pick one, and every avatar shows its symbol.
    @Entry public var profilePhoto: Image?
    /// Photos of the friends who show theirs, by athlete id, set at the app's root.
    @Entry public var friendPhotos: [String: Image] = [:]
}

extension Image {
    /// A saved profile photo's JPEG, or nil when it is no image.
    public init?(profileJPEG data: Data) {
        #if canImport(UIKit)
            guard let image = UIImage(data: data) else { return nil }
            self.init(uiImage: image)
        #else
            return nil
        #endif
    }
}

/// The lifter's avatar: their photo in a circle once they set one, and
/// `placeholder` until then.
public struct ProfileAvatar<Placeholder: View>: View {
    @Environment(\.profilePhoto) private var photo
    private let size: CGFloat
    private let placeholder: Placeholder

    public init(size: CGFloat, @ViewBuilder placeholder: () -> Placeholder) {
        self.size = size
        self.placeholder = placeholder()
    }

    public var body: some View {
        Group {
            if let photo {
                photo.resizable().scaledToFill().frame(width: size, height: size).clipShape(.circle)
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: Space.s4) {
        ProfileAvatar(size: 56) { Circle().fill(Palette.accent) }
        ProfileAvatar(size: 56) { Circle().fill(Palette.accent) }
            .environment(\.profilePhoto, Image(systemName: "photo"))
    }
    .padding()
    .background(Palette.bg)
}
