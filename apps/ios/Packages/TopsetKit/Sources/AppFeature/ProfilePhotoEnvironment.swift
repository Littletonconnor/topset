import DesignSystem
import Store
import SwiftUI

/// Hands the lifter's photo to every avatar below it, decoded once each time
/// it changes rather than on every redraw.
struct ProfilePhotoEnvironment: ViewModifier {
    private let photo = ProfilePhoto.shared
    @State private var image: Image?

    func body(content: Content) -> some View {
        content
            .environment(\.profilePhoto, image)
            .onChange(of: photo.jpeg, initial: true) { _, jpeg in
                image = jpeg.flatMap { Image(profileJPEG: $0) }
            }
    }
}

extension View {
    /// Shows the lifter's photo, once set in You › Account, in every avatar below.
    func profilePhoto() -> some View {
        modifier(ProfilePhotoEnvironment())
    }
}
