import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// The same program, side by side: a loading pin each, with a plate for every workout done this week and an
/// empty place for each still to do. A plate opens that workout lift by lift; the one button starts the
/// lifter's next.
public struct TogetherScreen: View {
    private let sync: SyncService
    private let onStart: (ProgramDay) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var states: [FriendsState]
    @Query private var finished: [Workout]
    @Query(WorkoutQuery.inProgress()) private var running: [Workout]
    /// Read when a workout or the friends' side changes, never in `body`.
    @State private var week: TogetherWeek?
    @State private var opened: TogetherDayRoute?
    @State private var sending: SharedLink?
    @State private var naming = false
    @State private var isStopping = false

    /// - Parameters:
    ///   - sync: sends a link made here, or the news that the lifter left.
    ///   - onStart: starts a workout of the program.
    public init(sync: SyncService, onStart: @escaping (ProgramDay) -> Void) {
        self.sync = sync
        self.onStart = onStart
        var finished = WorkoutQuery.completed()
        finished.fetchLimit = 1
        _finished = Query(finished)
    }

    public var body: some View {
        Group {
            if let week {
                if typeSize.isAccessibilitySize {
                    TogetherList(week: week, action: action(week)) { opened = TogetherDayRoute(dayKey: $0) }
                } else {
                    TogetherScene(week: week, action: action(week)) { opened = TogetherDayRoute(dayKey: $0) }
                }
            } else {
                Palette.bg.ignoresSafeArea()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar { menu }
        .navigationDestination(item: $opened) { route in
            if let week { TogetherDayScreen(dayKey: route.dayKey, week: week) }
        }
        .sheet(item: $sending) { link in
            LinkShareSheet(link) { picture in
                LinkBook(context: context).keep(picture, for: link.url)
                sync.schedule(after: .zero)
            }
        }
        .asksFirstName(isPresented: $naming) { name in
            let profile = Profile(context: context)
            if let athlete = profile.current() { profile.setName(name, for: athlete) }
        } then: {
            send()
        }
        .onAppear(perform: read)
        .onChange(of: states.first?.version) { read() }
        .onChange(of: finished.first?.updatedAt) { read() }
        .task {
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) { read() }
        }
    }

    private var menu: some View {
        MoreMenu {
            if week?.isFull == false {
                Button("Add a friend", systemImage: "person.badge.plus", action: send)
            }
            Button("Stop training together", systemImage: "person.2.slash", role: .destructive) { isStopping = true }
        }
        .confirmationDialog(Text(verbatim: TogetherText.stopTitle), isPresented: $isStopping, titleVisibility: .visible)
        {
            Button("Stop training together", role: .destructive, action: stop)
        } message: {
            Text(verbatim: TogetherText.stopDetail)
        }
    }

    /// What the foot of the screen offers: the next workout while it is this week's, else when it comes.
    private func action(_ week: TogetherWeek) -> TogetherAction? {
        guard let next = week.next else { return nil }
        guard next.isThisWeek else { return .wait(TogetherText.next(next)) }
        return running.isEmpty ? .start(next.day.name) { onStart(next.day) } : nil
    }

    private func read() {
        week = TogetherWeek.read(in: context)
        // The last friend left, or the lifter did.
        if week == nil { dismiss() }
    }

    private var program: Program? { ProgramBook(context: context).activeProgram() }

    private func send() {
        guard Profile(context: context).current()?.isUnnamed != true else {
            naming = true
            return
        }
        guard let program else { return }
        sending = SharedLink(
            url: ProgramBook(context: context).link(to: program), title: TogetherText.link(to: program.name),
            scene: .program(name: program.name, lines: program.linkLines, days: program.linkDays))
        sync.schedule(after: .zero)
    }

    private func stop() {
        guard let program else { return }
        ProgramBook(context: context).stopTogether(program)
        sync.schedule(after: .zero)
    }
}

/// The one thing at the foot of the week with friends.
enum TogetherAction {
    /// "Light Upper", and what starts it.
    case start(String, () -> Void)
    /// "Next is Heavy Upper, on Monday".
    case wait(String)
}

/// A workout of the program, opened from its plate.
struct TogetherDayRoute: Hashable, Identifiable {
    let dayKey: String
    var id: String { dayKey }
}
