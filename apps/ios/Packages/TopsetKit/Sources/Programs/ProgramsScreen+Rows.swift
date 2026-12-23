import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The Programs tab's records: All programs above the change log.
/// No counts beside the rows; the line under All programs says what's running.
extension ProgramsScreen {
    /// Makes the program the last 4 weeks make, off the main actor, by the
    /// lifter's goal, experience and rest, ready before From your last 4
    /// weeks can be tapped.
    func makeHistoryPlan() async {
        let athlete = Profile(context: context).current()
        let rest = (athlete?.preferences?.restCompoundSeconds ?? 150, athlete?.preferences?.restAccessorySeconds ?? 90)
        historyPlan = await ProgramFromHistory.plan(
            in: context.container, goal: athlete?.goal ?? .general,
            experience: athlete?.experience ?? .intermediate, rest: rest)
    }

    /// Run or walk: a tracked run or walk, outside or on a treadmill, without a program.
    var runOrWalk: some View {
        Section {
            Button {
                onRoute(.trackRun)
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Run or walk").foregroundStyle(Palette.ink)
                        Text("Distance and time, tracked as you go").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                } icon: {
                    RowIcon("figure.run")
                }
            }
            .listRowBackground(Palette.surface1)
        }
    }

    var records: some View {
        Section {
            if !programs.isEmpty {
                NavigationLink(value: ProgramsPath.library) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("All programs")
                            if let summary = Self.librarySummary(programs) {
                                Text(verbatim: summary).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        }
                    } icon: {
                        RowIcon("list.bullet.rectangle")
                    }
                }
                .listRowBackground(Palette.surface1)
            }
            NavigationLink(value: ProgramsPath.changeLog) {
                Label {
                    Text("Change log")
                } icon: {
                    RowIcon("clock.arrow.circlepath")
                }
            }
            .listRowBackground(Palette.surface1)
        }
    }

    /// + in the bar, a menu of the ways to start a program. The empty card
    /// offers the same, so + waits until a program runs.
    @ViewBuilder var newProgramMenu: some View {
        if current != nil {
            Menu {
                Button("Find my program", systemImage: "wand.and.stars") { newProgram = .forMe }
                Button("Build it yourself", systemImage: "square.and.pencil") { newProgram = .build }
                if !programs.isEmpty {
                    Button("Copy a program", systemImage: "doc.on.doc") { newProgram = .copy }
                }
                Button("Ask your AI", systemImage: "sparkles") { newProgram = .ask }
            } label: {
                Label("New program", systemImage: "plus").labelStyle(.iconOnly)
            }
        }
    }

    /// "Test starts Monday" for one program about to start, or
    /// "1 running · 3 finished" once there are several.
    static func librarySummary(_ programs: [Program], now: Date = .now) -> String? {
        let active = programs.first { $0.status == .active }
        let finished = programs.count - (active == nil ? 0 : 1)
        if let active, let calendar = active.calendar, !calendar.hasStarted(now: now), finished == 0 {
            return "\(active.name) starts \(calendar.firstDay.formatted(.dateTime.weekday(.wide)))"
        }
        guard programs.count > 1 else { return nil }
        guard let active else { return "\(finished) finished" }
        let state = active.calendar?.hasStarted(now: now) == false ? "1 starting" : "1 running"
        return "\(state) · \(finished) finished"
    }
}

/// Nothing running or starting: what a program does for you, and the ways to
/// start one: two questions lead to a ready-made one, Topset makes it from your last 4 weeks, you build it, or your AI does. Logging works the same with no
/// program at all.
struct EmptyProgramCard: View {
    /// The AI Ask names, once one is connected.
    let ai: AIClient?
    /// History has enough workouts, imported or logged, for From your last 4 weeks.
    var fromHistory = false
    let onStart: (ProgramStart) -> Void

    var body: some View {
        EmptyCard(
            systemImage: "list.bullet.rectangle", title: "Get a program that fits",
            message:
                "Say what you want most and get a full program: every lift, set and rep, with a reason for each."
        ) {
            CardButton("Find my program", systemImage: "wand.and.stars") { onStart(.forMe) }
            if fromHistory {
                CardButton("From your last 4 weeks", .gray, systemImage: "clock.arrow.circlepath") {
                    onStart(.fromHistory)
                }
            }
            CardButton("Build it yourself", .gray, systemImage: "square.and.pencil") { onStart(.build) }
            if let ai {
                CardButton(verbatim: String(localized: "Ask \(ai.name)"), .gray) { onStart(.ask) }
                    .leading(AIMark(client: ai.rawValue, size: 24))
            } else {
                CardButton("Ask your AI", .gray, systemImage: "sparkles") { onStart(.ask) }
            }
        }
    }
}
