import DesignSystem
import Store
import SwiftUI

/// The image a lifter shares: one moment in the landscape, or on flat blue or black, white type,
/// their name top left and the Stack mark top right. A new best and a
/// challenge's result are one big number beside the lift's drawing; a workout,
/// a month and a year name themselves and list their lifts. Drawn on the phone at a fixed text size,
/// so every card looks the same whatever the lifter's Dynamic Type.
struct ShareCard: View {
    enum Size: String, CaseIterable, Identifiable, Sendable {
        case square, story
        var id: Self { self }
        /// Points; rendered at 3×, so 1080 wide.
        var frame: CGSize { self == .square ? CGSize(width: 360, height: 360) : CGSize(width: 360, height: 640) }
    }

    enum Backdrop: String, CaseIterable, Identifiable, Sendable {
        case sunset, night, blue, black
        var id: Self { self }
        var isLand: Bool { self == .sunset || self == .night }
    }

    let moment: ShareMoment
    let name: String
    var size: Size = .square
    var backdrop: Backdrop = .sunset
    var weights = true

    var body: some View {
        ZStack(alignment: .topLeading) {
            ShareBackdrop(backdrop: backdrop, exerciseID: moment.isList ? nil : moment.exerciseID, size: size)
            if let exerciseID = moment.exerciseID, !moment.isList, !backdrop.isLand {
                ExerciseIcon(exerciseID, size: size == .square ? 140 : 240)
                    .frame(
                        maxWidth: .infinity, maxHeight: .infinity, alignment: size == .square ? .topTrailing : .center
                    )
                    .padding(.top, size == .square ? 56 : 0)
                    .padding(.trailing, size == .square ? Space.s4 : 0)
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Space.s2) {
                    FriendFace(id: "me", name: name, me: true, size: 28)
                    Text(verbatim: name).font(.topsetHeadline)
                    Spacer(minLength: 0)
                    StackBars(size: 22, tint: Palette.onAccent)
                }
                if moment.isList {
                    ShareCardList(moment: moment, size: size, weights: weights)
                } else {
                    // Over the sky in the landscape, clear of the lifter.
                    if backdrop.isLand { words.padding(.top, Space.s4) }
                    Spacer(minLength: 0)
                    if !backdrop.isLand { words }
                }
            }
            .padding(Space.s5)
        }
        .foregroundStyle(Palette.onAccent)
        .frame(width: size.frame.width, height: size.frame.height)
        .environment(\.colorScheme, .dark)
        .dynamicTypeSize(.large)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(spacing: Space.s1) {
                if moment.kind == .best {
                    Image(systemName: "star.fill").foregroundStyle(Palette.record)
                }
                Text(verbatim: moment.kicker)
            }
            .font(.topsetCallout)
            Text(verbatim: moment.title).font(.topsetTitle3)
            Text(verbatim: weights ? moment.headline : moment.headlineWithoutWeights)
                .font(.topsetLargeTitle)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(verbatim: weights ? moment.detail : moment.detailWithoutWeights)
                .font(.topsetFootnote)
                .opacity(0.85)
                .lineLimit(2)
        }
    }
}
