import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A muscle whose sets the lifter is changing, with what Topset suggests.
struct MuscleChoice: Identifiable, Hashable {
    var line: WeeklyCheckIn.MuscleLine
    /// Sets a week Topset suggests; nil when the lifter tapped the row.
    var suggested: Double?
    var id: MuscleGroup { line.group }
}

/// The check-in's highlights, muscles, next block and AI, and what their buttons do.
extension CheckInScreen {
    /// The top three not yet seen, then the rest behind one row.
    @ViewBuilder
    var highlightsSection: some View {
        let top = checkIn.highlights.top
        let rest = checkIn.highlights.all.filter { item in !top.contains { $0.key == item.key } }
        if !top.isEmpty || !rest.isEmpty {
            Section {
                ForEach(top) { HighlightRow(item: $0, isDone: acted.contains($0.key), act: act) }
                if !rest.isEmpty {
                    DisclosureGroup(isExpanded: $showingMore) {
                        ForEach(rest) { HighlightRow(item: $0, isDone: acted.contains($0.key), act: act) }
                    } label: {
                        Text(verbatim: String(localized: "\(rest.count) more from this week")).font(.topsetBody)
                    }
                }
            } header: {
                SectionLabel(top.contains(where: \.asksForDecision) ? "Needs a look" : "Highlights")
            }
        }
    }

    /// The muscles off their range first, each with how far; the rest behind one row.
    var musclesSection: some View {
        Section {
            let (off, inRange) = MuscleSetsRow.split(checkIn.muscles)
            ForEach(off) { muscleButton($0) }
            if !inRange.isEmpty {
                DisclosureGroup {
                    ForEach(inRange) { muscleButton($0) }
                } label: {
                    Text(verbatim: MuscleSetsRow.inRangeText(inRange.count, of: checkIn.muscles.count))
                        .font(.topsetBody)
                }
            }
        } header: {
            SectionLabel("Planned sets a week")
        } footer: {
            Text("Tap a muscle to raise or lower its sets.")
        }
    }

    private func muscleButton(_ line: WeeklyCheckIn.MuscleLine) -> some View {
        Button {
            muscle = MuscleChoice(line: line, suggested: nil)
        } label: {
            MuscleSetsRow(line: line, top: MuscleSetsRow.top(checkIn.muscles)).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Changes its sets from next week"))
    }

    var nextBlockSection: some View {
        Section {
            Button {
                showingNextBlock = true
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: String(localized: "Block \(checkIn.block + 1)")).foregroundStyle(Palette.ink)
                        if let next = checkIn.nextBlock {
                            Text(verbatim: next.summary).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    }
                } icon: {
                    RowIcon("arrow.forward.circle")
                }
            }
        } header: {
            SectionLabel("Next block")
        }
    }

    /// The AI's take when it saved one for this week; else, with an AI connected, a row to ask it.
    @ViewBuilder
    var aiSection: some View {
        if let id = checkIn.reportID, let headline = checkIn.reportHeadline {
            Section {
                NavigationLink {
                    ReportLookupScreen(id: id)
                } label: {
                    Text(verbatim: headline).font(.topsetBody).foregroundStyle(Palette.ink)
                }
            } header: {
                SectionLabel("Your AI's take")
            }
        } else if let ai = connections.first {
            Section {
                Button {
                    asking = .checkIn(
                        programID: checkIn.programID, week: checkIn.week, from: checkIn.firstDay, to: checkIn.lastDay)
                } label: {
                    Label(
                        String(localized: "Ask \(ai.client.name) about week \(checkIn.week)"), systemImage: "sparkles")
                }
            }
        }
    }

    /// A highlight's button: what it offers, done here and undoable.
    func act(_ item: CheckInHighlight) {
        guard let program else { return }
        let book = ProgramBook(context: context)
        switch item.action {
        case .goalHelp, .raiseGoal:
            guard var suggestion = suggestions.first(where: { $0.exerciseID == item.exerciseId }) else { return }
            if item.action == .raiseGoal, let projected = goalProjection(item.exerciseId) {
                suggestion.suggested = projected
            }
            editing = suggestion
        case .changeSets:
            guard let group = item.group, let line = checkIn.muscles.first(where: { $0.group == group }) else { return }
            opened = item
            muscle = MuscleChoice(line: line, suggested: item.to)
        case .lighterWeek:
            let written = book.lighterWeek(in: program)
            guard !written.isEmpty else { return }
            finish(String(localized: "Next week runs lighter"), nil, highlight: item.key)
        case .addWeek:
            let entry = book.addWeek(to: program)
            guard entry != nil else { return }
            finish(String(localized: "The block runs a week longer"), entry, highlight: item.key)
        case nil:
            break
        }
    }

    private func goalProjection(_ exerciseID: String?) -> GoalSet? {
        checkIn.goals.first { $0.exerciseID == exerciseID }?.progress?.projected
    }

    func save(_ set: GoalSet, for suggestion: GoalSuggestion) {
        guard let program else { return }
        ProgramBook(context: context).setGoal(set, exerciseID: suggestion.exerciseID, for: program)
        editing = nil
        Task { await rebuild() }
    }

    func changeSets(_ choice: MuscleChoice, by change: Int) {
        let highlight = opened
        muscle = nil
        guard let program, change != 0 else { return }
        let entry = ProgramBook(context: context).changeSets(choice.line.group, by: change, in: program)
        guard entry != nil else { return }
        let sets = HouseText.sets(choice.line.sets + Double(change))
        finish(
            String(localized: "\(PlanReview.name(choice.line.group)): \(sets) sets a week from next week"), entry,
            highlight: highlight?.key)
        Task { await rebuild() }
    }

    /// Says what changed at the top, and turns the highlight that offered it to Done.
    private func finish(_ text: String, _ entry: ChangeEntry?, highlight: String?) {
        done = Done(text: text, entry: entry, highlight: highlight)
        if let highlight { acted.insert(highlight) }
        CheckInBuilder.setActed(acted, on: checkIn)
    }

    func undo(_ entry: ChangeEntry, highlight: String?) {
        ProgramBook(context: context).undo(entry)
        done = nil
        if let highlight { acted.remove(highlight) }
        CheckInBuilder.setActed(acted, on: checkIn)
        Task { await rebuild() }
    }

    func loadSuggestions() async {
        suggestions = await CheckInBuilder.suggestions(
            in: context.container, programID: checkIn.programID, at: .now)
    }

    /// The check-in again after a change, worked out off the main actor.
    func rebuild() async {
        if let fresh = await CheckInBuilder.build(
            in: context.container, programID: checkIn.programID, week: checkIn.week, at: .now)
        {
            checkIn = fresh
        }
        await loadSuggestions()
    }
}
