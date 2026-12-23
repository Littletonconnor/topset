import Contracts
import DesignSystem
import SwiftUI

/// A program's block as a climb, with its words over the sky: the program or
/// the week on top and the detail under it. At the largest text sizes the
/// words stand above the picture instead.
struct ProgramClimb: View {
    let plan: ProgramSpec
    /// The calendar's week now, or nil before it starts or once stopped.
    let current: Int?
    var done = false
    let title: String
    let detail: String
    /// The week whose days show below, when a tap on the climb picks one.
    var selected: Binding<Int>?

    static let height: CGFloat = 224

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let light = TrailLight(at: .now)
        VStack(alignment: .leading, spacing: 0) {
            if typeSize.isAccessibilitySize {
                words(title: Palette.ink, detail: Palette.ink2).padding(.bottom, Space.s3)
            }
            BlockClimb(
                weeks: plan.weeks, easy: Set(plan.deload?.weeks ?? []), current: current, done: done, light: light,
                selected: selected
            ) {
                ProfileAvatar(size: 34) {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Palette.onPlate)
                        .frame(width: 34, height: 34)
                        .background(Palette.plateBlue, in: .circle)
                }
            }
            .frame(height: Self.height)
            .overlay(alignment: .topLeading) {
                if !typeSize.isAccessibilitySize {
                    words(title: light.ink, detail: light.ink).padding(.trailing, 56).allowsHitTesting(false)
                }
            }
        }
    }

    private func words(title titleInk: Color, detail detailInk: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title).font(.topsetTitle2).foregroundStyle(titleInk)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2).minimumScaleFactor(0.8)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: detail).font(.topsetFootnote.weight(.semibold)).foregroundStyle(detailInk)
        }
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s4)
    }
}
