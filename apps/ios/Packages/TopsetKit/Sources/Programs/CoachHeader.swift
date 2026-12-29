import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The top of the week's answer: what it is on the sky, and what the lifter did that shows it: their sets on a bar,
/// their nights or their weeks of cardio.
struct CoachHeader: View {
    private let sky: CoachSky
    private let title: String
    private let picture: HeaderPicture
    private let place: SkyPlace
    private let light: TrailLight

    /// Kept clear beside the words, for the moon.
    private static let moon: CGFloat = 72

    init(_ advice: CoachAdvice, proof: WeekProof?, place: SkyPlace, light: TrailLight) {
        sky = CoachSky(advice, proof: proof)
        title = CoachText.title(advice.answer)
        picture = Self.picture(sky.picture, proof: proof)
        self.place = place
        self.light = light
    }

    var body: some View {
        SkyHeader(picture, place: place, light: light) {
            SkyWords(eyebrow: sky.eyebrow, title: title, detail: sky.detail)
                .padding(.trailing, sky.picture == .nights ? Self.moon : 0)
        } ground: {
            switch sky.ground {
            case .pair(let now, let aim): GroundPair(now, aim)
            case .words(let why):
                Text(verbatim: why).fixedSize(horizontal: false, vertical: true).padding(.horizontal, Space.s5)
            case nil: EmptyView()
            }
        }
    }

    static func picture(_ picture: CoachSky.Picture, proof: WeekProof?) -> HeaderPicture {
        switch (picture, proof) {
        case (.sets(let done, let toGo), _): .sets(done: done, toGo: toGo)
        case (.lifter(let lift), _): .lifter(lift)
        case (.nights, let proof?):
            .nights(
                proof.nights, usual: proof.sleep?.usual, first: day(proof.firstNight), last: day(proof.lastNight))
        case (.weeks, let proof?):
            .weeks(
                proof.weeks.map {
                    .init(amount: $0.amount, label: CoachText.bar($0.amount, proof.measure), day: day($0.start))
                }, symbol: proof.isRunning ? "figure.run" : "figure.mixed.cardio")
        case (.nights, nil), (.weeks, nil), (.land, _): .land
        }
    }

    /// "Dec 14".
    private static func day(_ date: Date) -> String { date.formatted(.dateTime.month(.abbreviated).day()) }
}
