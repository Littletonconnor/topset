import SwiftUI

/// One page of a `SkyTour`: a few words on a sky that fills the screen, one large picture standing on the ground, and
/// what it comes to under it. Words too tall for the screen scroll.
public struct SkyStep<Words: View, Ground: View>: View {
    private let picture: HeaderPicture
    private let place: StepPlace
    private let light: TrailLight
    private let words: Words
    private let ground: Ground

    /// - Parameters:
    ///   - words: over the picture, in the sky's own ink.
    ///   - ground: under it, on the ground, in white.
    public init(
        _ picture: HeaderPicture, place: StepPlace, light: TrailLight, @ViewBuilder words: () -> Words,
        @ViewBuilder ground: () -> Ground
    ) {
        self.picture = picture
        self.place = place
        self.light = light
        self.words = words()
        self.ground = ground()
    }

    /// The ground is at least this deep, so the pages of a tour stand on one line.
    private static var depth: CGFloat { 150 }

    public var body: some View {
        let room = StandRoom.step(place.size.height)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) { words }
                    .onSky(light)
                    .padding(.horizontal, Space.s5)
                Spacer(minLength: Space.s6)
                HeaderPictureView(picture: picture, light: light, room: room)
                    .frame(height: picture.height(width: place.size.width, in: room))
                    .anchorPreference(key: PictureBounds.self, value: .bounds) { $0 }
                // In a stack, so a page with nothing on the ground keeps its depth.
                VStack(alignment: .leading, spacing: 0) { ground }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: Self.depth, alignment: .top)
                    .padding(.top, Space.s3)
            }
            .padding(.top, place.top + Space.s3)
            .padding(.bottom, place.bottom + Space.s3)
            .frame(maxWidth: .infinity, minHeight: place.size.height, alignment: .leading)
            .backgroundPreferenceValue(PictureBounds.self) { bounds in
                GeometryReader { proxy in
                    if let bounds { sky(proxy.settled(bounds), room: room) }
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .scrollEdgeEffectHidden(true, for: .all)
        .background(light.ground)
        .environment(\.colorScheme, light.scheme)
        .ignoresSafeArea()
    }

    private func sky(_ picture: CGRect, room: StandRoom) -> some View {
        let plate = self.picture.plate(in: picture, room: room)
        return OpenSky(
            light: light, clear: picture.minY, floor: picture.maxY - self.picture.foot, plate: plate.middle,
            radius: plate.radius)
    }
}

/// Where the picture stands, for the sky behind it.
private nonisolated struct PictureBounds: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

#Preview {
    SkyStep(
        .lifter("overhead-press"),
        place: StepPlace(top: 100, bottom: 90, size: CGSize(width: 402, height: 874)), light: .night
    ) {
        SkyWords(eyebrow: "Next week", title: "2 more sets for shoulders", detail: "Overhead Press is stuck.")
    } ground: {
        GroundFigures(
            [.init(id: "a", title: "Tuesday", detail: "4 sets, was 3", sets: .init(now: 4, before: 3))], light: .night)
    }
}
