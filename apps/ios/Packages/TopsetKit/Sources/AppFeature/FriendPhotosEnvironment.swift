import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Hands friends' photos to every face below it, made into images once each
/// time one arrives, changes or goes rather than on every redraw.
struct FriendPhotosEnvironment: ViewModifier {
    @Query private var photos: [FriendPhotoState]
    @State private var images: [String: Image] = [:]

    func body(content: Content) -> some View {
        content
            .environment(\.friendPhotos, images)
            .onChange(of: photos.map { "\($0.id) \($0.version)" }, initial: true) {
                images = Dictionary(
                    photos.compactMap { photo in Image(profileJPEG: photo.jpeg).map { (photo.id, $0) } },
                    uniquingKeysWith: { first, _ in first })
            }
    }
}

extension View {
    /// Shows each friend's photo, while they share it, in every face below.
    func friendPhotos() -> some View {
        modifier(FriendPhotosEnvironment())
    }
}
