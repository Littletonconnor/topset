import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// The Train tab: Lifting and Cardio, each a tap to start and neither inside
/// the other. Lifting is the program running or about to start, or the way to
/// one; Cardio is the last two kinds. Drafts from your AI wait between them,
/// and an empty workout and All programs come last.
public struct ProgramsScreen: View {
    let onRoute: (ProgramsRoute) -> Void
    /// The running program's week with friends, a page Friends draws.
    let togetherPage: () -> AnyView

    @Query(ProgramQuery.all()) var programs: [Program]
    @Query(ProgramQuery.pendingProposals()) var proposals: [Proposal]
    /// The last two weeks' workouts: enough to tell which days of this program week are done.
    @Query var recent: [Workout]
    @Query(WorkoutQuery.inProgress()) var running: [Workout]
    /// The hero card's next day, worked out when the workouts or the program change, never in `body`.
    @State private var cardNext: ProgramCard.Next?
    /// The workouts done in each week of its program, for the card's stacks.
    @State private var doneByWeek: [Int] = []
    @Query private var friends: [FriendsState]
    /// The friends on that program and how this week stands; nil without any.
    @State private var together: TogetherWeek?
    @Binding var newProgram: ProgramStart?
    /// A week of the running program to open, from Today or a notification; cleared once it is open.
    @Binding private var openWeek: Int?
    @State var path = NavigationPath()
    /// The program Copy or Run it again was asked for, while its sheet shows.
    @State var copying: Program?
    @State var runningAgain: Program?
    /// New programs closed before they were finished, and the one being gone on with.
    @AppStorage(KeptPlan.key) private var keptPlans: Data?
    @State var unfinished: [KeptPlan] = []
    @State var continuing: KeptPlan?
    @State var toast: ToastMessage?
    /// Ask your AI asked for Connect your AI; it opens once the sheet is gone.
    @State private var connectAfterClose = false
    /// The program the last 4 weeks make, built off the main actor as the tab
    /// opens, so From your last 4 weeks shows only when there is one and opens at once.
    @State var historyPlan: ProgramSpec?
    /// What that program was last made from.
    @State var historyPlanMark: PhoneMark?
    /// Lifting long enough to test a max, or building up to one already.
    @State var offersMaxDay = false
    @Environment(\.modelContext) var context

    /// - Parameter newProgram: the new-program sheet showing, if any. `AppFeature`
    ///   owns it so onboarding's last step can open the builder or Ask your AI.
    ///   `openWeek` is a week of the running program to open on.
    public init(
        newProgram: Binding<ProgramStart?>, openWeek: Binding<Int?> = .constant(nil),
        together: @escaping () -> AnyView = { AnyView(EmptyView()) },
        onRoute: @escaping (ProgramsRoute) -> Void
    ) {
        _newProgram = newProgram
        _openWeek = openWeek
        self.onRoute = onRoute
        togetherPage = together
        let now = Date.now
        _recent = Query(
            WorkoutQuery.completed(in: DateInterval(start: now.addingTimeInterval(-14 * 86_400), end: .distantFuture)))
    }

    public var body: some View {
        NavigationStack(path: $path) {
            hub
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Palette.bg)
                .navigationTitle("Train")
                .navigationDestination(for: Program.self) { programScreen($0).timed(as: .plan) }
                .navigationDestination(for: OpenedWeek.self) {
                    programScreen($0.program, startWeek: $0.week).timed(as: .plan)
                }
                .navigationDestination(for: ProgramsPath.self) { destination($0).timed(as: .trainPage) }
                .toolbar { newProgramMenu }
                .toast($toast)
                .sheet(item: $newProgram, onDismiss: openConnectIfAsked) { start in
                    NewProgramSheet(start: start, historyPlan: historyPlan) {
                        connectAfterClose = true
                        newProgram = nil
                    }
                }
                .sheet(item: $runningAgain) { RunAgainSheet(program: $0) }
        }
        .sheet(item: $copying) { NewProgramSheet(start: .copy, source: $0) }
        .sheet(item: $continuing) { NewProgramSheet(start: .build, kept: $0) }
        .onChange(of: keptPlans, initial: true) { unfinished = KeptPlan.newPrograms(in: keptPlans) }
        .onAppear(perform: openTour)
        .onChange(of: openWeek, initial: true) { showOpenWeek() }
        .task { await makeHistoryPlan() }
        .onAppear {
            offersMaxDay =
                MaxDayRun.current() != nil
                || MaxDayPick.isOffered(to: Profile(context: context).current(), in: context)
        }
        .onChange(of: nextKey, initial: true) {
            cardNext = nextForCard()
            doneByWeek = stacksForCard()
            together = TogetherWeek.read(in: context)
        }
        .onChange(of: friends.first?.version) { together = TogetherWeek.read(in: context) }
    }

    private func programScreen(_ program: Program, startWeek: Int? = nil) -> some View {
        ProgramScreen(
            program: program, startWeek: startWeek, onRoute: onRoute, onDelete: delete,
            onCopy: { copying = $0 }, onRunAgain: { runningAgain = $0 },
            onChangeLog: { path.append(ProgramsPath.changeLog) })
    }

    /// Goes back to the list without animation, then deletes the program, so
    /// no screen draws a deleted row.
    func delete(_ program: Program) {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) { path = NavigationPath() }
        Task {
            await Task.yield()
            KeptPlan.forget(program.id)
            ProgramBook(context: context).delete(program)
        }
    }

    private func openConnectIfAsked() {
        guard connectAfterClose else { return }
        connectAfterClose = false
        onRoute(.connectAI)
    }

    /// Debug builds launched with -TopsetScreen programs-<page> open that page.
    private func openTour() {
        switch ScreenTour.page(in: "programs") {
        case "program": if let current { path.append(current) }
        case "week":
            if let current, let week = CheckInBuilder.weeks(of: current).first {
                path.append(OpenedWeek(program: current, week: week))
            }
        case "build": newProgram = .build
        case "ask": newProgram = .ask
        case "coach": newProgram = .coachProgram
        case "find": newProgram = .forMe
        case "ready": newProgram = .readyMade
        case "library": path.append(ProgramsPath.library)
        case "together": path.append(ProgramsPath.together)
        case "cardio-target": path.append(ProgramsPath.cardioTarget)
        case "changelog": path.append(ProgramsPath.changeLog)
        default: break
        }
    }

    private var hub: some View {
        List {
            TitledListSection("Lifting") {
                if let current {
                    ProgramCard(
                        program: current, next: cardNext, done: doneByWeek, isTraining: !running.isEmpty,
                        together: together,
                        onOpen: { path.append(current) }, onStart: { onRoute(.startDay($0)) })
                } else {
                    EmptyProgramCard(
                        onFind: { newProgram = .forMe },
                        onEmpty: running.isEmpty ? { onRoute(.startWorkout) } : nil)
                }
            }
            drafted
            upNext
            drafts
            cardio
            others
        }
    }

    var current: Program? {
        programs.first { $0.status == .active }
    }
}

extension ProgramsScreen {
    /// Opens the running program on the week asked for, over whatever the tab showed.
    fileprivate func showOpenWeek() {
        guard let week = openWeek else { return }
        openWeek = nil
        guard let current else { return }
        path = NavigationPath([OpenedWeek(program: current, week: week)])
    }
}

/// What the running program's card shows, worked out apart from `body`.
extension ProgramsScreen {
    /// Changes when the day turns, or a recent workout, the running program's
    /// start or version, or one of its days this week does.
    /// Plain numbers and ids, so comparing it on each draw formats nothing.
    fileprivate struct NextKey: Equatable {
        let workouts: Int
        let newest: String?
        let revs: Int
        let program: String?
        let startedOn: String?
        let resumes: Int
        let version: Int
        let today: Date
        let overrides: Set<String>
    }

    fileprivate var nextKey: NextKey {
        NextKey(
            workouts: recent.count, newest: recent.first?.id, revs: recent.reduce(0) { $0 + $1.rev },
            program: current?.id, startedOn: current?.startedOn,
            resumes: current?.resumes.count ?? 0, version: current?.current?.number ?? 0,
            today: Calendar.current.startOfDay(for: .now),
            overrides: Set((current?.overrides ?? []).filter(\.isActive).map(\.id)))
    }

    fileprivate func stacksForCard() -> [Int] {
        guard let current, let plan = current.current?.plan, let calendar = current.calendar else { return [] }
        let all = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: calendar.interval)) } ?? []
        return calendar.doneByWeek(days: plan.days, log: ProgramLog(programID: current.id, workouts: all))
    }

    fileprivate func nextForCard() -> ProgramCard.Next? {
        guard let current, let plan = current.current?.plan, let calendar = current.calendar else { return nil }
        let book = ProgramBook(context: context)
        guard
            let next = ProgramCard.next(
                plan, calendar: calendar, log: ProgramLog(programID: current.id, workouts: recent),
                at: ProgramCard.Moment(changes: book.changesAhead(in: current)))
        else { return nil }
        // As its workout opens, a deload week's fewer sets included, so its minutes match Today's.
        let opened = book.opening(next.day, in: current, on: next.date).day
        return ProgramCard.Next(
            day: opened, planned: next.planned, date: next.date, label: next.label, isDue: next.isDue)
    }
}

#Preview {
    ProgramsScreen(newProgram: .constant(nil)) { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
