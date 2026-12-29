import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The one choice in a program's last week. Keep going runs the program again
/// from the day after it ends, with a switch for each change Topset suggests;
/// or pick a new program. Says what happens when the lifter doesn't choose. It stands on a night's ground.
struct WhatsNextChoice: View {
    let next: BlockCheckIn
    @Binding var keepsGoing: Bool
    /// The changes switched off.
    @Binding var off: Set<String>

    var body: some View {
        let changes = next.changes.filter(\.isReady)
        VStack(alignment: .leading, spacing: Space.s3) {
            card(isPicked: keepsGoing) {
                NextChoiceRow(
                    title: String(localized: "\(next.programName) again"),
                    detail: Self.length(next, changes: changes.count), isSelected: keepsGoing
                ) { keepsGoing = true }
                if keepsGoing {
                    ForEach(changes) { change in
                        Divider().padding(.leading, Space.s4)
                        row(change)
                    }
                }
            }
            card(isPicked: !keepsGoing) {
                NextChoiceRow(
                    title: String(localized: "A new program"),
                    detail: String(localized: "Two questions, or build your own"), isSelected: !keepsGoing
                ) { keepsGoing = false }
            }
            Text(verbatim: Self.unanswered(next)).font(.topsetFootnote).foregroundStyle(TrailLight.night.groundInk)
                .padding(.horizontal, Space.s1)
        }
        .motion(.layout, value: keepsGoing)
    }

    /// An answer on its own card, ringed once it is the one picked.
    private func card(isPicked: Bool, @ViewBuilder _ rows: () -> some View) -> some View {
        VStack(spacing: 0) { rows() }
            .cardSurface()
            .overlay {
                RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accentText, lineWidth: 2)
                    .opacity(isPicked ? 1 : 0)
            }
    }

    /// The change and its reason, with a switch.
    private func row(_ change: BlockCheckIn.Change) -> some View {
        Toggle(
            isOn: Binding(
                get: { !off.contains(change.id) },
                set: { isOn in
                    if isOn { off.remove(change.id) } else { off.insert(change.id) }
                })
        ) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: change.line).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                Text(verbatim: EffortScale.current.reworded(change.reason)).font(.topsetFootnote).foregroundStyle(
                    Palette.ink2)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
    }
}

extension WhatsNextChoice {
    /// "6 more weeks, with these changes", "6 more weeks, with no changes", "1 week to test your maxes".
    static func length(_ next: BlockCheckIn, changes: Int) -> String {
        if next.isTest { return String(localized: "1 week to test your maxes") }
        let weeks =
            next.weeks == 1 ? String(localized: "1 more week") : String(localized: "\(next.weeks) more weeks")
        switch changes {
        case 0: return String(localized: "\(weeks), with no changes")
        case 1: return String(localized: "\(weeks), with this change")
        default: return String(localized: "\(weeks), with these changes")
        }
    }

    /// What happens when the lifter leaves without choosing.
    static func unanswered(_ next: BlockCheckIn) -> String {
        String(
            localized:
                "Don’t choose, and \(next.programName) starts again \(weekday(next.startsOn)) with no changes.")
    }

    static func title(keepsGoing: Bool) -> String {
        keepsGoing ? String(localized: "Keep it going") : String(localized: "Start a new one")
    }

    /// "Same plan from Monday, with new goals."
    static func detail(_ next: BlockCheckIn, keepsGoing: Bool) -> String {
        guard keepsGoing else { return String(localized: "Pick what you want to get better at.") }
        return next.isTest
            ? String(localized: "Test your maxes from \(weekday(next.startsOn)).")
            : String(localized: "Same plan from \(weekday(next.startsOn)), with new goals.")
    }

    private static func weekday(_ date: Date) -> String { date.formatted(.dateTime.weekday(.wide)) }
}

/// One of two answers: a radio mark, what it is and what it means.
struct NextChoiceRow: View {
    let title: String
    let detail: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s3) {
                RadioMark(isSelected: isSelected)
                AnswerText(title: title, detail: detail)
                Spacer(minLength: 0)
            }
            .padding(Space.s4)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
