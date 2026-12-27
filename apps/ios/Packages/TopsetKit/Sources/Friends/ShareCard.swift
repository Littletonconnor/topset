import DesignSystem
import Store
import SwiftUI

/// The picture a lifter shares: a workout with every lift, or one PR, in plain
/// type on white or black, their face and the Stack mark along the foot. Drawn
/// on the phone at a fixed text size, so every picture looks the same whatever
/// the lifter's Dynamic Type.
struct ShareCard: View {
    enum Size: String, CaseIterable, Identifiable, Sendable {
        case square, story
        var id: Self { self }
        /// Points; rendered at 3×, so 1080 wide.
        var frame: CGSize { self == .square ? CGSize(width: 360, height: 360) : CGSize(width: 360, height: 640) }
        /// Around the words. A story keeps clear of the bars Instagram lays over its top and foot.
        var margin: CGSize { self == .square ? CGSize(width: 24, height: 24) : CGSize(width: 26, height: 84) }
    }

    enum Background: String, CaseIterable, Identifiable, Sendable {
        case white, black
        var id: Self { self }
        var scheme: ColorScheme { self == .white ? .light : .dark }
        var color: Color { self == .white ? .white : .black }
    }

    let moment: ShareMoment
    let name: String
    var size: Size = .square
    var background: Background = .white
    var weights = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                switch moment {
                case .workout(let workout): ShareCardList(workout: workout, size: size, weights: weights)
                case .best(let best): ShareCardBest(best: best, size: size, weights: weights)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            HStack(spacing: Space.s2) {
                FriendFace(id: "me", name: name, me: true, size: 26)
                Text(verbatim: name).font(.topsetPicture(15)).foregroundStyle(Palette.ink2)
                Spacer(minLength: 0)
                StackBars(size: 21, tint: Palette.ink, still: true)
            }
        }
        .lineLimit(1).inFixedShape()
        .monospacedDigit()
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, size.margin.width)
        .padding(.vertical, size.margin.height)
        .frame(width: size.frame.width, height: size.frame.height)
        .background(background.color)
        .environment(\.colorScheme, background.scheme)
        .dynamicTypeSize(.large)
    }
}

/// "PR" on a shared picture, beside a lift or over a PR's own.
struct ShareCardTag: View {
    var large = false

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Text("PR")
            .font(.topsetPicture(large ? 16 : 13, .bold))
            .foregroundStyle(Palette.record)
            .padding(.horizontal, large ? 10 : 7)
            .frame(height: large ? 26 : 20)
            .background(
                Palette.recordFill.opacity(scheme == .dark ? 0.22 : 0.5), in: .rect(cornerRadius: large ? 8 : 6)
            )
            .fixedSize()
    }
}
