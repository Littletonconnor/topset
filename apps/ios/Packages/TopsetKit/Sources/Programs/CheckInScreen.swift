import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One week's check-in, the one page to read each week: the verdict, the
/// week's days, hard sets and ratings, each goal against where it should be,
/// up to three highlights with their next step, and each muscle's sets. The
/// block's last week also starts the next block. Built on the phone; the
/// lifter's AI, when asked, adds its take above the numbers.
public struct CheckInScreen: View {
    @State var checkIn: WeeklyCheckIn
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) var context
    @Query var programs: [Program]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) var connections: [AIConnection]
    /// The week's workouts, for its bar.
    @State var plates: [FinishWeek.Plate] = []
    /// Each main lift's goal as the goal sheet offers it, worked out off the main actor.
    @State var suggestions: [GoalSuggestion] = []
    @State var editing: GoalSuggestion?
    @State var muscle: MuscleChoice?
    @State var showingMore = false
    @State var showingNextBlock = false
    @State var asking: AskTopic?
    /// The last change made here, with the change-log line that undoes it.
    @State var done: Done?
    /// The highlight whose sets are being changed in the sheet.
    @State var opened: CheckInHighlight?
    /// The highlights whose button changed the program, by key.
    @State var acted: Set<String>

    /// A change made here: what it did, how to undo it and the highlight that offered it.
    struct Done {
        var text: String
        var entry: ChangeEntry?
        var highlight: String?
    }

    public init(checkIn: WeeklyCheckIn, onRoute: @escaping (ProgramsRoute) -> Void) {
        _checkIn = State(initialValue: checkIn)
        _acted = State(initialValue: CheckInBuilder.acted(on: checkIn))
        self.onRoute = onRoute
        let id = checkIn.programID
        _programs = Query(filter: #Predicate<Program> { $0.id == id })
    }

    public var body: some View {
        List {
            header
            if let done { doneNotice(done) }
            if !checkIn.goals.isEmpty { goalsSection }
            highlightsSection
            weekSection
            musclesSection
            if checkIn.nextBlock != nil { nextBlockSection }
            aiSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(String(localized: "Week \(checkIn.week) check-in"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { suggestion in
            GoalSheet(suggestion: suggestion) { set in save(set, for: suggestion) }
        }
        .sheet(item: $muscle, onDismiss: { opened = nil }) { choice in
            MuscleSetsSheet(choice: choice) { change in changeSets(choice, by: change) }
        }
        .sheet(isPresented: $showingNextBlock) {
            if let block = checkIn.nextBlock {
                NextBlockScreen(checkIn: block) { showingNextBlock = false }
            }
        }
        .sheet(item: $asking) { topic in
            AskAISheet(topic: topic) {
                asking = nil
                onRoute(.connectAI)
            }
        }
        .onDisappear { ProgramBook(context: context).markRead(checkIn) }
        .onAppear {
            plates = FinishWeek.plates(from: checkIn.firstDay, through: checkIn.lastDay, in: context)
        }
        .task { await loadSuggestions() }
    }

    var program: Program? { programs.first }

    /// Weeks of training left after this one.
    var weeksLeft: Int { max(0, checkIn.weeks - checkIn.week) }

    @ViewBuilder
    private var header: some View {
        Section {
            VStack(alignment: .leading, spacing: Space.s1) {
                SectionLabel(verbatim: checkIn.title)
                // Without goals the verdict is the days trained, which the bar below says.
                if checkIn.hasGoalProgress {
                    Text(verbatim: checkIn.verdict).font(.topsetTitle2).foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .listRowBackground(Color.clear)
        }
        .listSectionSpacing(Space.s2)
        Section {
            // The bar as the lifter left it: bare steel is a day that was planned and not trained.
            VStack {
                WeekLoadBar(
                    plates: plates.map { LoadedBar.Plate(color: .blue, name: $0.name, gold: $0.newBest) },
                    planned: checkIn.daysPlanned, caption: "days")
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(checkIn.daysDone) of \(checkIn.daysPlanned) days"))
            .listRowInsets(EdgeInsets())
            .listRowBackground(Palette.surface1)
        }
    }

    private var weekSection: some View {
        Section {
            FigureRow {
                StatFigure("Hard sets", value: HouseText.sets(checkIn.hardSets))
                if checkIn.ratingShift != nil {
                    StatFigure("Ratings", value: CheckInText.ratings(checkIn.ratingShift))
                }
            }
            .padding(.vertical, Space.s1)
        } header: {
            SectionLabel(verbatim: DateRangeText.days(from: checkIn.firstDay, to: checkIn.lastDay))
        }
    }

    private var goalsSection: some View {
        Section {
            ForEach(checkIn.goals) { line in
                Button {
                    editing = suggestions.first { $0.exerciseID == line.exerciseID }
                } label: {
                    GoalProgressRow(line: line, weeksLeft: weeksLeft).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint(Text("Changes the goal"))
            }
        } header: {
            SectionLabel("Goals")
        }
    }

    private func doneNotice(_ done: Done) -> some View {
        Section {
            Notice(.info, systemImage: "checkmark.circle", title: Text(verbatim: done.text)) {
                if let entry = done.entry {
                    Button("Undo") { undo(entry, highlight: done.highlight) }.buttonStyle(.pill)
                }
            }
        }
    }
}
