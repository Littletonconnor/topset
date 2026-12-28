import Contracts
import DesignSystem
import SwiftUI

/// A program's block as stacks of plates, one for each workout done, with its
/// words over the sky: the program or the week on top and the detail under it.
/// At the largest text sizes the words stand above the picture instead.
struct ProgramStacks: View {
    let plan: ProgramSpec
    /// The workouts done in each week; empty for a plan not yet started.
    var done: [Int] = []
    /// The calendar's week now, or nil before it starts or once stopped.
    let current: Int?
    let title: String
    let detail: String
    /// The week whose days show below, when a tap on a stack picks one.
    var selected: Binding<Int>?
    /// Every phase of the program, drawn side by side; `current` and `selected` then count through all their weeks.
    var phases: ProgramPhases?

    static let height: CGFloat = 224
    /// Taller by the line that names the phases.
    static let phasesHeight: CGFloat = 236

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.skyTime) private var skyTime

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        VStack(alignment: .leading, spacing: 0) {
            if typeSize.isAccessibilitySize {
                words(title: Palette.ink, detail: Palette.ink2).padding(.bottom, Space.s3)
            }
            stacks(light)
                .frame(height: phases == nil ? Self.height : Self.phasesHeight)
                .overlay(alignment: .topLeading) {
                    if !typeSize.isAccessibilitySize {
                        words(title: light.ink, detail: light.ink).allowsHitTesting(false)
                    }
                }
        }
    }

    private func stacks(_ light: TrailLight) -> BlockStacks {
        guard let parts = phases?.parts else {
            return BlockStacks(
                done: done.count == plan.weeks ? done : Array(repeating: 0, count: plan.weeks),
                planned: plan.days.count, easy: Set(plan.deload?.weeks ?? []), current: current, light: light,
                selected: selected)
        }
        return BlockStacks(
            done: parts.flatMap(\.done), planned: parts.map(\.planned).max() ?? 1,
            easy: Set(parts.flatMap { part in part.easy.map { part.before + $0 } }), current: current, light: light,
            selected: selected,
            phases: parts.map { StackPhase($0.name, weeks: $0.weeks, planned: $0.planned, before: $0.before) })
    }

    /// "9 of 40 workouts".
    static func tally(_ done: [Int], of plan: ProgramSpec) -> String {
        String(localized: "\(done.reduce(0, +)) of \(plan.weeks * plan.days.count) workouts")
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
