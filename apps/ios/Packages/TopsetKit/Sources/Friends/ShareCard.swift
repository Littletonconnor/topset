import DesignSystem
import Store
import SwiftUI
import Training

/// The picture a lifter sends: a workout's lifts out at sunset with every top
/// set listed on the ground under them, or one PR on its own bar. Their face
/// and Topset's name along the foot, so a friend knows whose it is and where it
/// came from. Drawn on the phone at a fixed text size, so every picture looks
/// the same whatever the lifter's Dynamic Type.
struct ShareCard: View {
    nonisolated enum Size: Sendable {
        /// As tall as the lifts need, for a message.
        case post
        /// 9 by 16.
        case story

        /// Around the words. A story keeps clear of the bars Instagram lays over its top and foot.
        var top: CGFloat { self == .post ? 18 : 84 }
        var bottom: CGFloat { self == .post ? 22 : 70 }
        var side: CGFloat { self == .post ? 24 : 26 }
    }

    let moment: ShareMoment
    let scene: LinkScene
    let name: String
    var size: Size = .post
    var weights = true

    nonisolated static let storyHeight: CGFloat = 640
    private static let foot: CGFloat = 26
    private static let light = ShareLand.light

    /// How tall the picture is, in points.
    static func height(of moment: ShareMoment, in size: Size) -> CGFloat {
        guard size == .post else { return storyHeight }
        return landHeight(of: moment, in: size) + underLand(moment, in: size)
    }

    /// The scene's part: a fixed height on a post, what the list leaves on a story.
    static func landHeight(of moment: ShareMoment, in size: Size) -> CGFloat {
        guard size == .post else { return storyHeight - underLand(moment, in: size) }
        switch moment {
        case .workout: return 224
        case .best: return 300
        }
    }

    /// The ground: the lifts, then the foot.
    private static func underLand(_ moment: ShareMoment, in size: Size) -> CGFloat {
        switch moment {
        case .workout(let workout):
            Space.s2 + ShareCardList.height(of: workout.lines, in: size) + 20 + foot + size.bottom
        case .best: 18 + foot + size.bottom
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ShareLand(scene, height: Self.landHeight(of: moment, in: size))
                .overlay(alignment: .topLeading) {
                    words.padding(.top, size.top).padding(.horizontal, size.side).onSky(Self.light)
                }
            VStack(alignment: .leading, spacing: 0) {
                if case .workout(let workout) = moment {
                    ShareCardList(lines: workout.lines, size: size, weights: weights).padding(.top, Space.s2)
                }
                Spacer(minLength: 0)
                signature
            }
            .padding(.horizontal, size.side)
            .padding(.bottom, size.bottom)
        }
        .lineLimit(1).inFixedShape()
        .monospacedDigit()
        .foregroundStyle(.white)
        .frame(width: ShareLand.width, height: Self.height(of: moment, in: size), alignment: .top)
        .background(ShareLand.ground)
        .environment(\.colorScheme, .dark)
        .dynamicTypeSize(.large)
    }

    @ViewBuilder
    private var words: some View {
        switch moment {
        case .workout(let workout): title(workout.name, 40, workout.detail, 18)
        case .best(let best):
            if let figure = best.line(weights: weights) {
                title(figure, 58, String(localized: "\(best.name) PR"), 21)
            } else {
                title(best.name, 44, String(localized: "New PR"), 21)
            }
        }
    }

    private func title(_ words: String, _ large: CGFloat, _ detail: String, _ small: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: words)
                .font(.topsetPicture(large, .heavy))
                .tracking(-large * 0.03)
                .minimumScaleFactor(0.5)
            Text(verbatim: detail)
                .font(.topsetPicture(small, .semibold))
                .minimumScaleFactor(0.7)
        }
    }

    /// Who, and Topset by name: the mark alone tells a friend nothing.
    private var signature: some View {
        HStack(spacing: Space.s2) {
            FriendFace(id: "me", name: name, me: true, size: Self.foot)
            Text(verbatim: name).font(.topsetPicture(16))
            Spacer(minLength: 0)
            StackBars(size: 17, tint: .white, still: true)
            Text(verbatim: "Topset").font(.topsetPicture(17, .bold)).fixedSize()
        }
        .frame(height: Self.foot)
    }
}

/// "PR" on a shared picture, beside a lift.
struct ShareCardTag: View {
    var body: some View {
        Text("PR")
            .font(.topsetPicture(13, .bold))
            .foregroundStyle(Palette.record)
            .padding(.horizontal, 7)
            .frame(height: 20)
            .background(Palette.recordFill.opacity(0.28), in: .rect(cornerRadius: 6))
            .fixedSize()
    }
}

#Preview {
    let lifts = ["back-squat", "romanian-deadlift", "leg-press", "leg-extension", "lying-leg-curl", "hip-thrust", "a"]
    let workout = { (count: Int) in
        ShareMoment.workout(
            SharedWorkout(
                name: "Lower", detail: "65 min · 14 sets · 2 PRs",
                lines: lifts.prefix(count).map {
                    SharedWorkout.Line(
                        exerciseID: $0, name: $0 == "romanian-deadlift" ? "Romanian Deadlift" : "Back Squat",
                        figure: "8 reps", figureWithoutWeights: "4 sets", isBest: $0 != "leg-press", sets: 4)
                }))
    }
    VStack {
        ShareCard(moment: workout(3), scene: workout(3).linkScene(weights: true, gym: nil), name: "Connor")
        ShareCard(moment: workout(7), scene: workout(7).linkScene(weights: true, gym: nil), name: "Connor")
        ShareCard(
            moment: workout(3), scene: workout(3).linkScene(weights: true, gym: nil), name: "Connor", size: .story)
    }
}
