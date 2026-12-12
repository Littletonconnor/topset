import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One version from the change log: who made it and when, what it changed
/// against the version before (the Review changes layout), and one grey
/// action named for what it does. Undo asks once, in a sheet.
struct VersionScreen: View {
    let program: Program
    let number: Int
    /// After an undo or a go-back: what to say, and how to redo it.
    let onChanged: (UndoToast.Message) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false

    var body: some View {
        Group {
            if let version {
                content(version)
            } else {
                ContentUnavailableView("Version not found", systemImage: "doc.questionmark")
            }
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: "Version \(number)"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var version: ProgramVersion? { program.versions.first { $0.number == number } }
    private var previous: ProgramVersion? { program.versions.first { $0.number == number - 1 } }
    private var isCurrent: Bool { program.current?.number == number && program.status == .active }

    private func content(_ version: ProgramVersion) -> some View {
        let review = PlanReview(from: previous?.plan, to: version.plan) { Catalog.exercise($0)?.input }
        return ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                VStack(alignment: .leading, spacing: Space.s3) {
                    ReviewAuthor(
                        ProgramTimeline.who(version.authorName), name: version.authorName,
                        meta:
                            "\(ProgramTimeline.when(version.createdAt, now: .now, calendar: .current)) · version \(number)\(isCurrent ? " · current" : "")"
                    )
                    Text(verbatim: number == 1 ? "Built \(version.plan.name)" : version.summary)
                        .font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: "\(program.name), from week \(version.effectiveFromWeek).")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    if let reason = version.reason, !reason.isEmpty {
                        ReviewQuote(reason).padding(.top, Space.s2)
                    }
                }
                ReviewSummary([
                    .init(
                        "Exercises", value: "\(review.exercisesAfter)",
                        note: previous == nil || review.exercisesAfter == review.exercisesBefore
                            ? nil : String(format: "%+d", review.exercisesAfter - review.exercisesBefore)),
                    previous == nil || review.setsBefore == review.setsAfter
                        ? .init("Sets a week", value: "\(review.setsAfter)")
                        : .init("Sets a week", value: "\(review.setsAfter)", before: "\(review.setsBefore)"),
                    .init("From", value: "Wk \(version.effectiveFromWeek)"),
                ])
                review.sections()
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s6)
        }
        .safeAreaBar(edge: .bottom) {
            if let action = action(version) {
                VStack(spacing: Space.s2) {
                    SecondaryButton(action.title, systemImage: "arrow.uturn.backward") { confirming = true }
                    Text(verbatim: action.footer)
                        .font(.topsetFootnote).foregroundStyle(Palette.ink3).multilineTextAlignment(.center)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .sheet(isPresented: $confirming) {
            if let action = action(version) {
                UndoSheet(title: action.sheetTitle, steps: action.steps, confirm: action.confirm) {
                    confirming = false
                    perform(version)
                }
            }
        }
    }

    private struct Action {
        let title: LocalizedStringKey
        let footer: String
        let sheetTitle: String
        let steps: [(String, String)]
        let confirm: LocalizedStringKey
    }

    /// Undo for the current version, go back for an older one, nothing for
    /// version 1 of the running program or any version of an ended one.
    private func action(_ version: ProgramVersion) -> Action? {
        guard program.status == .active, let current = program.current else { return nil }
        let next = current.number + 1
        if isCurrent {
            guard let previous else { return nil }
            return Action(
                title: "Undo this change",
                footer:
                    "Your program goes back to version \(previous.number)’s plan, saved as version \(next). Nothing is deleted.",
                sheetTitle: "Undo “\(version.summary)”?",
                steps: [
                    (
                        "Back to version \(previous.number)’s plan",
                        "From this week on. Your logged workouts don’t change."
                    ),
                    ("Saved as version \(next)", "Version \(number) stays in the log, so you can redo it."),
                ],
                confirm: "Undo change")
        }
        return Action(
            title: "Go back to this version",
            footer: "Saved as version \(next), from this week on. Nothing is deleted.",
            sheetTitle: "Go back to version \(number)?",
            steps: [
                (
                    "Your program becomes version \(number)’s plan",
                    "From this week on. Your logged workouts don’t change."
                ),
                ("Saved as version \(next)", "Version \(current.number) stays in the log, so you can come back to it."),
            ],
            confirm: "Go back")
    }

    private func perform(_ version: ProgramVersion) {
        let book = ProgramBook(context: context)
        let undone = isCurrent ? version : program.current
        if isCurrent, let entry = book.entry(creating: version, of: program), entry.isUndoable {
            book.undo(entry)
        } else if isCurrent, let previous {
            book.restore(previous, of: program)
        } else {
            book.restore(version, of: program)
        }
        let saved = program.current?.number ?? number
        let redo: (() -> Void)? = undone.map { target in
            { ProgramBook(context: context).restore(target, of: program) }
        }
        onChanged(UndoToast.Message(text: "Undone. Saved as version \(saved).", redo: redo))
        dismiss()
    }
}

/// Asks once before an undo: what comes off, and that it is saved as a new
/// version so it can be redone.
struct UndoSheet: View {
    let title: String
    let steps: [(String, String)]
    let confirm: LocalizedStringKey
    let onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s5) {
            Text(verbatim: title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    if index > 0 { Divider().overlay(Palette.separator) }
                    HStack(alignment: .top, spacing: Space.s3) {
                        Text(verbatim: "\(index + 1)")
                            .font(.system(.footnote, design: .rounded, weight: .bold))
                            .foregroundStyle(Palette.ink2)
                            .frame(width: 26, height: 26)
                            .background(Palette.fillControl, in: .circle)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: step.0).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                            Text(verbatim: step.1).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(Space.s4)
                }
            }
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.lg))
            VStack(spacing: Space.s1) {
                PrimaryButton(confirm, action: onConfirm)
                Button("Cancel") { dismiss() }
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            }
        }
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s6)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
