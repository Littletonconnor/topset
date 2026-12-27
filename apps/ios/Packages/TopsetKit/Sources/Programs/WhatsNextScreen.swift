import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// "What's next?", from the program's last week: what the weeks came to, then
/// one choice. Keep going runs the program again from the day after it ends,
/// with a switch for each change Topset suggests; or pick a new program. Says
/// what happens when the lifter doesn't choose.
public struct WhatsNextScreen: View {
    let review: WeeklyCheckIn
    let next: BlockCheckIn
    /// Finds a new program, or opens the builder.
    let onNew: (ProgramStart) -> Void
    let onClose: () -> Void

    @Environment(\.modelContext) private var context
    @State private var off: Set<String> = []
    @State private var keepsGoing = true

    /// Nil outside a program's last week, when there is nothing to choose.
    public init?(
        review: WeeklyCheckIn, onNew: @escaping (ProgramStart) -> Void, onClose: @escaping () -> Void
    ) {
        guard let next = review.nextBlock else { return nil }
        self.review = review
        self.next = next
        self.onNew = onNew
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    header
                    if !review.results.isEmpty { ProgramResultsCard(review: review) }
                    keepGoing
                    pickNew
                    Text(verbatim: Self.unanswered(next)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s1)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .titleOnScroll(String(localized: "What’s next?"))
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { onClose() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                dock.padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
            }
        }
        .cue(.selection, trigger: off)
        .cue(.selection, trigger: keepsGoing)
        .onAppear { off = ProgramBook(context: context).answer(to: next) ?? [] }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("What’s next?").font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text("\(next.programName) ends \(next.endsOn.formatted(.dateTime.weekday(.wide).month(.wide).day()))")
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
        }
        .padding(.top, Space.s2)
    }

    /// Running it again, with each change and its reason under it while it is picked.
    private var keepGoing: some View {
        let changes = next.changes.filter(\.isReady)
        return VStack(spacing: 0) {
            NextChoiceRow(
                title: String(localized: "Keep going with \(next.programName)"),
                detail: Self.length(next, changes: changes.count), isSelected: keepsGoing
            ) { keepsGoing = true }
            if keepsGoing {
                ForEach(changes) { change in
                    Divider().padding(.leading, Space.s4)
                    row(change)
                }
            }
        }
        .cardSurface()
    }

    private var pickNew: some View {
        NextChoiceRow(
            title: String(localized: "Pick a new program"),
            detail: String(localized: "Two questions, or build your own"), isSelected: !keepsGoing
        ) { keepsGoing = false }
        .cardSurface()
    }

    @ViewBuilder private var dock: some View {
        if keepsGoing {
            PrimaryButton(String(localized: "Keep going from \(Self.weekday(next.startsOn))"), detail: nil) {
                ProgramBook(context: context).answer(next, off: off)
                onClose()
            }
        } else {
            VStack(spacing: Space.s2) {
                PrimaryButton("Find my program") { onNew(.forMe) }
                SecondaryButton("Build it yourself") { onNew(.build) }
            }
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

extension WhatsNextScreen {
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

    static func weekday(_ date: Date) -> String { date.formatted(.dateTime.weekday(.wide)) }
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
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.title2)
                    .inFixedShape()
                    .foregroundStyle(isSelected ? Palette.accentText : Palette.ink3)
                    .accessibilityHidden(true)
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
