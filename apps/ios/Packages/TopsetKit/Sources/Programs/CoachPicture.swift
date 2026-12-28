import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The picture that shows the week's answer, drawn from what the lifter did:
/// their nights, their weeks of cardio, or the muscle's sets on a bar. An answer with none has no picture.
struct CoachPicture: View {
    private enum Kind {
        case nights(WeekProof, CoachSleep)
        case weeks(WeekProof)
        case sets(from: Double, to: Double, words: (now: String, aim: String))
    }

    private let kind: Kind?

    init(_ answer: CoachAnswer, proof: WeekProof?) {
        switch answer.kind {
        case .shortSleep: kind = proof.flatMap { proof in proof.sleep.map { Kind.nights(proof, $0) } }
        case .moreCardio: kind = proof.map { Kind.weeks($0) }
        case .limit, .missed, .gap, .stoppingEarly, .shortRest, .tired, .moreSets, .newLift:
            kind = CoachText.setsNow(answer).map {
                Kind.sets(from: answer.from ?? 0, to: answer.to ?? 0, words: $0)
            }
        }
    }

    var body: some View {
        switch kind {
        case .nights(let proof, let sleep): nights(proof, sleep)
        case .weeks(let proof):
            WeekBars(
                proof.weeks.map {
                    .init(
                        amount: $0.amount, label: CoachText.bar($0.amount, proof.measure), day: Self.day($0.start))
                }, symbol: proof.isRunning ? "figure.run" : "figure.mixed.cardio"
            )
            .clipShape(.rect(cornerRadius: Radius.xl))
        case .sets(let from, let to, let words):
            Card {
                VStack(alignment: .leading, spacing: Space.s3) {
                    SetSleeve(done: Int(from), target: Int(to.rounded(.up))).frame(height: 84)
                    caption(words.now, words.aim)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        case nil: EmptyView()
        }
    }

    private func nights(_ proof: WeekProof, _ sleep: CoachSleep) -> some View {
        let words = CoachText.nights(sleep)
        return VStack(alignment: .leading, spacing: 0) {
            NightBars(
                proof.nights, usual: sleep.usual, dates: (Self.day(proof.firstNight), Self.day(proof.lastNight)))
            caption(words.now, words.usual)
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private func caption(_ strong: String, _ rest: String) -> some View {
        Text("\(Text(verbatim: strong).fontWeight(.semibold).foregroundStyle(Palette.ink)) \(rest)")
            .font(.topsetCallout)
            .foregroundStyle(Palette.ink2)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// "Dec 14".
    private static func day(_ date: Date) -> String { date.formatted(.dateTime.month(.abbreviated).day()) }
}
