import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// A program's phases on its page: the week picked on its pins, and the list
/// that opens each phase.
extension ProgramScreen {
    /// A phase that waits for the one before it to end: no start of its own to pick.
    var isPhaseAhead: Bool { program.status == .waiting && (program.phase?.number ?? 1) > 1 }

    /// A phase that is over while a later one runs: nothing to pick up or run again here.
    var isPhaseBehind: Bool {
        guard !program.isInUse, let own = phases?.part(program) else { return false }
        return phases?.parts.contains { $0.number > own.number && $0.status == .active } ?? false
    }

    /// "Phase 1 of 3", the name of one still ahead, or "Week 3 of 8" for a program with one phase.
    func pictureTitle(_ calendar: ProgramCalendar) -> String {
        guard let phase = program.phase else { return calendar.weekText(week) }
        return isPhaseAhead ? phase.name : String(localized: "Phase \(phase.number) of \(phase.of)")
    }

    /// The week under a phase's title, or when one still ahead starts: "Starts Mon, Feb 1, when More Reps ends".
    func pictureDetail(_ weekDetail: String, calendar: ProgramCalendar) -> String {
        guard program.phase != nil else { return weekDetail }
        guard isPhaseAhead, week == 1, let part = phases?.part(program),
            let before = phases?.parts.last(where: { $0.number < part.number })
        else { return "\(calendar.weekText(week)) · \(weekDetail)" }
        guard part.first > .now else { return String(localized: "Starts when \(before.name) ends") }
        return String(localized: "\(part.when()), when \(before.name) ends")
    }

    /// The week picked on a picture of every phase; a week of another phase opens that phase on it.
    var pickedWeek: Binding<Int> {
        guard let phases, let own = phases.part(program) else { return $week }
        return Binding(
            get: { own.before + week },
            set: { picked in
                guard let place = phases.place(ofWeek: picked) else { return }
                if place.part.id == own.id {
                    week = place.week
                } else if let phase = ProgramBook(context: context).phases(of: program).first(where: {
                    $0.id == place.part.id
                }) {
                    openPhase = OpenedWeek(program: phase, week: place.week)
                }
            })
    }

    /// Every phase, the one running marked; the others open.
    @ViewBuilder var phasesSection: some View {
        if let phases {
            TitledSection("Phases") {
                VStack(spacing: 0) {
                    ForEach(phases.parts) { part in
                        if part.id != phases.parts.first?.id { Divider().padding(.leading, PhaseRow.inset) }
                        if part.id == program.id {
                            row(part)
                        } else {
                            Button {
                                pickedWeek.wrappedValue = part.before + 1
                            } label: {
                                row(part)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .cardSurface()
            }
        }
    }

    private func row(_ part: ProgramPhases.Part) -> some View {
        PhaseRow(
            part.name, liftID: part.liftID, when: part.when(), work: part.work,
            mark: part.status == .active ? .now : part.id == program.id ? .none : .opens)
    }

    /// One phase opened from another's page.
    func phaseScreen(_ opened: OpenedWeek) -> some View {
        ProgramScreen(
            program: opened.program, startWeek: opened.week, onRoute: onRoute, onDelete: onDelete, onCopy: onCopy,
            onRunAgain: onRunAgain, onChangeLog: onChangeLog)
    }
}
