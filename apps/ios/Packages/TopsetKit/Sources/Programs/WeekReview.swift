import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// How a finished week went, under its days on the program's page: one
/// suggestion at most, where each goal stands, and the sets each muscle gets
/// behind a row. A coach's answer takes the suggestion's place and opens its own page. Built on the phone; the lifter's AI, when it wrote about the
/// week, adds its take at the end.
struct WeekReview: View {
    let program: Program
    let week: Int
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) var context
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    /// The week, worked out off the main actor as it is picked.
    @State var review: WeeklyCheckIn?
    /// Each main lift's goal as the goal sheet offers it.
    @State var goals: ProgramGoals?
    @State var editing: ProgramGoal?
    /// The set the goal sheet opens on, from the suggestion.
    @State var suggested: GoalSet?
    /// The goal sheet was opened from the suggestion, so saving answers it.
    @State var answering = false
    /// The coach's answer, open on its own page.
    @State var coaching: WeeklyCheckIn?
    /// The coach's fix the lifter took after this week.
    @State var fixTaken: CoachMemory.Taken?
    /// The last change made here, with the change-log line that undoes it.
    @State var done: Done?
    @State private var showingMuscles = false
    @State private var asking: AskTopic?
    @State private var connectAfterAsk = false

    /// A change made here: what it did, how to undo it, and whether it took the suggestion.
    struct Done {
        var text: String
        var entry: ChangeEntry?
        var tookSuggestion: Bool
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s6) {
            if let done { doneNotice(done) }
            if let fixTaken { takenNotice(fixTaken) }
            if let review {
                if let advice = review.advice {
                    coachRow(advice) { coaching = review }
                } else if let suggestion = review.suggestion {
                    SuggestionCard(
                        text: CheckInText.suggestion(suggestion, projected: projected(suggestion.exerciseId)),
                        take: { take(suggestion) }, dismiss: { answer(true) })
                }
                if !review.goals.isEmpty { goalsCard(review) }
                if !review.muscles.isEmpty || review.reportID != nil || (program.isInUse && !connections.isEmpty) {
                    rows(review)
                }
            }
        }
        .sheet(item: $editing, onDismiss: goalSheetClosed) { goal in
            GoalSheet(goal: goal, by: goals?.by, suggested: suggested) { set in save(set, for: goal) }
        }
        .sheet(item: $coaching, onDismiss: openConnectIfAsked) { review in
            CoachScreen(review: review, onClose: { _ in closeCoach() }) {
                connectAfterAsk = true
                coaching = nil
            }
        }
        .sheet(item: $asking, onDismiss: openConnectIfAsked) { topic in
            AskAISheet(topic: topic) {
                connectAfterAsk = true
                asking = nil
            }
        }
        .navigationDestination(isPresented: $showingMuscles) {
            if let review {
                MuscleSetsScreen(review: review, canChange: program.isInUse) { choice, change in
                    changeSets(choice.line.group, from: choice.line.sets, by: change, tookSuggestion: false)
                }
            }
        }
        .task {
            await load()
            // Read once it is on the page: its row on Today has done its job.
            if let review { ProgramBook(context: context).markRead(review) }
        }
    }

    private func goalsCard(_ review: WeeklyCheckIn) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Goals").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                if let line = review.goalsLine {
                    Text(verbatim: line).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
            .padding(.horizontal, Space.s1)
            VStack(spacing: 0) {
                ForEach(review.goals) { line in
                    if line.id != review.goals.first?.id {
                        Divider().padding(.leading, Space.s4 + GoalProgressRow.drawing + Space.s3)
                    }
                    Button {
                        editing = goals?.goals.first { $0.exerciseID == line.exerciseID }
                    } label: {
                        GoalProgressRow(line).padding(.horizontal, Space.s4).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .disabled(!program.isInUse)
                    .accessibilityHint(Text("Changes the goal"))
                }
            }
            .padding(.vertical, Space.s1)
            .cardSurface()
        }
    }

    /// Sets per muscle, then the AI's take on the week, or a row to ask for one with an AI connected.
    private func rows(_ review: WeeklyCheckIn) -> some View {
        VStack(spacing: 0) {
            if !review.muscles.isEmpty {
                PageRow("Sets per muscle", systemImage: "chart.bar", detail: MuscleSetsRow.summary(review.muscles)) {
                    showingMuscles = true
                }
            }
            if let id = review.reportID, let headline = review.reportHeadline {
                if !review.muscles.isEmpty { Divider().padding(.leading, PageRow.inset) }
                NavigationLink {
                    ReportLookupScreen(id: id)
                } label: {
                    PageRowLabel(String(localized: "Your AI's take"), systemImage: "sparkles", detail: headline)
                }
                .buttonStyle(.plain)
            } else if program.isInUse, let ai = connections.first {
                if !review.muscles.isEmpty { Divider().padding(.leading, PageRow.inset) }
                PageRow(
                    "Ask \(ai.client.name) about week \(week)", systemImage: "sparkles",
                    detail: String(localized: "It reads the week and says what stood out")
                ) {
                    asking = .checkIn(
                        programID: review.programID, week: week, from: review.firstDay, to: review.lastDay)
                }
            }
        }
        .cardSurface()
    }

    private func doneNotice(_ done: Done) -> some View {
        Notice(.info, systemImage: "checkmark.circle", title: Text(verbatim: done.text)) {
            if let entry = done.entry {
                Button("Undo") { undo(entry, tookSuggestion: done.tookSuggestion) }.buttonStyle(.pill)
            }
        }
    }

    private func openConnectIfAsked() {
        guard connectAfterAsk else { return }
        connectAfterAsk = false
        onRoute(.connectAI)
    }
}

/// The one change worth making after a week: what to do, why, and two answers.
struct SuggestionCard: View {
    let text: CheckInText.Suggestion
    let take: () -> Void
    let dismiss: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("One suggestion").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                Text(verbatim: text.title).font(.topsetTitle3).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: text.detail).font(.topsetCallout).foregroundStyle(Palette.ink2)
                HStack(spacing: Space.s2) {
                    Button(text.button, action: take).buttonStyle(.pillProminent)
                    Button("Not now", action: dismiss).buttonStyle(.pill)
                }
                .padding(.top, Space.s1)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
