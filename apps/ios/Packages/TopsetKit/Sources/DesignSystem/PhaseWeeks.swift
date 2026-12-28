import SwiftUI

/// One phase of a program in its picture: a name under its own weeks.
public struct StackPhase: Hashable, Sendable {
    let name: String
    let weeks: Int
    /// The workouts its week asks for.
    let planned: Int
    /// The weeks of the phases before it.
    let before: Int

    public init(_ name: String, weeks: Int, planned: Int, before: Int) {
        self.name = name
        self.weeks = weeks
        self.planned = planned
        self.before = before
    }

    /// True for a week of this phase, counting through all of them.
    func holds(_ week: Int) -> Bool { week > before && week <= before + weeks }
}

/// What stands under a program's stacks when it has several phases: each
/// week's number, from 1 again in every phase, and the phase's name. The one
/// that holds the week shown is bold. A whole column takes the tap.
struct PhaseWeeks: View {
    let phases: [StackPhase]
    /// The width a week has.
    let column: CGFloat
    /// The week shown, counting through every phase.
    @Binding var week: Int
    /// A phase and one of its weeks, for VoiceOver.
    let spoken: (StackPhase, Int) -> String

    /// Narrower than this, only the week shown has room for its number.
    private static let room: CGFloat = 18

    var body: some View {
        HStack(spacing: StackShape.phaseGap) {
            ForEach(phases, id: \.before) { phase in
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        ForEach(1...max(phase.weeks, 1), id: \.self) { number($0, in: phase) }
                    }
                    Text(verbatim: phase.name)
                        .font(.topsetFootnote.weight(phase.holds(week) ? .bold : .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .inFixedShape()
                        .padding(.horizontal, -StackShape.phaseGap / 2)
                        .frame(height: 18)
                        .padding(.bottom, Space.s2)
                        .accessibilityHidden(true)
                }
                .frame(width: column * CGFloat(phase.weeks))
            }
        }
        .padding(.horizontal, StackShape.margin)
    }

    private func number(_ own: Int, in phase: StackPhase) -> some View {
        let through = phase.before + own
        let isOn = through == week
        return Button {
            week = through
        } label: {
            Color.clear
                .overlay(alignment: .bottom) {
                    Text(verbatim: "\(own)")
                        .font(.topsetFootnote.weight(isOn ? .bold : .medium))
                        .monospacedDigit()
                        .foregroundStyle(isOn ? Color.black : .white)
                        .fixedSize()
                        .frame(minWidth: 24, minHeight: 24)
                        .background(isOn ? Color.white : .clear, in: .capsule)
                        .inFixedShape()
                        .opacity(isOn || column >= Self.room ? 1 : 0)
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: spoken(phase, through)))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var week = 3
    let phases = [
        StackPhase("More Reps", weeks: 4, planned: 4, before: 0),
        StackPhase("Heavier", weeks: 4, planned: 4, before: 4), StackPhase("Peak", weeks: 3, planned: 4, before: 8),
    ]
    BlockStacks(
        done: [4, 4, 2, 0, 0, 0, 0, 0, 0, 0, 0], planned: 4, easy: [], current: 3, light: .day, selected: $week,
        phases: phases
    )
    .frame(height: 236)
}
