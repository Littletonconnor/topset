import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// What a finished week leads to, under its days on the program's page: how it
/// went on a page of its own, the sets each muscle gets, and the lifter's AI's
/// take on it, or a row to ask for one with an AI connected.
struct WeekReview: View {
    let program: Program
    let week: Int
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    /// The week, worked out off the main actor as it is picked.
    @State private var review: WeeklyCheckIn?
    /// The last change to a muscle's sets, with the change-log line that undoes it.
    @State private var done: (text: String, entry: ChangeEntry)?
    @State private var showingMuscles = false
    @State private var asking: AskTopic?
    @State private var connectAfterAsk = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s6) {
            if let done {
                Notice(.info, systemImage: "checkmark.circle", title: Text(verbatim: done.text)) {
                    Button("Undo") { undo(done.entry) }.buttonStyle(.pill)
                }
            }
            if let review { rows(review) }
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
                    changeSets(choice.line, by: change)
                }
            }
        }
        // Again after a change made on the week's own page.
        .task(id: program.current?.number) { await load() }
    }

    private func rows(_ review: WeeklyCheckIn) -> some View {
        VStack(spacing: 0) {
            PageRow("How week \(week) went", systemImage: "calendar", detail: WeekText.headline(review)) {
                onRoute(.week(review))
            }
            if !review.muscles.isEmpty {
                Divider().padding(.leading, PageRow.inset)
                PageRow("Sets per muscle", systemImage: "chart.bar", detail: MuscleSetsRow.summary(review.muscles)) {
                    showingMuscles = true
                }
            }
            if let id = review.reportID, let headline = review.reportHeadline {
                Divider().padding(.leading, PageRow.inset)
                NavigationLink {
                    ReportLookupScreen(id: id)
                } label: {
                    PageRowLabel(String(localized: "Your AI's take"), systemImage: "sparkles", detail: headline)
                }
                .buttonStyle(.plain)
            } else if program.isInUse, let ai = connections.first {
                Divider().padding(.leading, PageRow.inset)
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

    private func changeSets(_ line: WeeklyCheckIn.MuscleLine, by change: Int) {
        guard change != 0, let entry = ProgramBook(context: context).changeSets(line.group, by: change, in: program)
        else { return }
        done = (WeekChangeText.changed(line.group, to: line.sets + Double(change)), entry)
    }

    private func undo(_ entry: ChangeEntry) {
        ProgramBook(context: context).undo(entry)
        done = nil
    }

    private func load() async {
        if let fresh = await CheckInBuilder.build(
            in: context.container, programID: program.id, week: week, at: .now)
        {
            review = fresh
        }
    }

    private func openConnectIfAsked() {
        guard connectAfterAsk else { return }
        connectAfterAsk = false
        onRoute(.connectAI)
    }
}
