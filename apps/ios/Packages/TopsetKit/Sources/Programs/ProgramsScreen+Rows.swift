import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The Train tab's rows under Lifting, its cardio, and its + menu.
extension ProgramsScreen {
    /// Makes the program the last 4 weeks make, off the main actor, by the
    /// lifter's goal, experience and rest, ready before From your last 4
    /// weeks can be tapped.
    /// Coming back to Train with nothing saved since keeps the one already made.
    func makeHistoryPlan() async {
        let mark = PhoneMark(LocalDate.string(for: .now))
        guard mark != historyPlanMark else { return }
        let athlete = Profile(context: context).current()
        let rest = (athlete?.preferences?.restCompoundSeconds ?? 150, athlete?.preferences?.restAccessorySeconds ?? 90)
        historyPlan = await ProgramFromHistory.plan(
            in: context.container, goal: athlete?.goal ?? .general,
            experience: athlete?.experience ?? .intermediate, rest: rest)
        if !Task.isCancelled { historyPlanMark = mark }
    }

    /// Cardio: the last two kinds in one tap, and every kind behind All cardio.
    var cardio: some View {
        TitledListSection("Cardio") {
            Button("All cardio") { onRoute(.trackRun) }
        } content: {
            CardioTiles { onRoute(.startCardio($0)) }
        }
    }

    /// The program that takes over next, under the one running until then.
    @ViewBuilder var upNext: some View {
        if let next = programs.first(where: { $0.status == .waiting }), let calendar = next.calendar {
            Section {
                NavigationLink(value: next) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: next.name).foregroundStyle(Palette.ink)
                            Text(verbatim: ProgramCard.eyebrow(calendar))
                                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    } icon: {
                        RowIcon("calendar")
                    }
                }
                .listRowBackground(Palette.surface1)
            }
        }
    }

    /// The shelves of ready-made programs with none running, an empty workout beside one that is, and
    /// All programs once there is one the card doesn't show. The change log is in a program's ⋯.
    @ViewBuilder var others: some View {
        let hasLibrary = programs.count > 1 || (current == nil && !programs.isEmpty)
        let hasEmpty = current != nil && running.isEmpty
        if hasEmpty || hasLibrary || current == nil {
            Section {
                if current == nil { readyMade.listRowBackground(Palette.surface1) }
                if hasEmpty {
                    Button {
                        onRoute(.startWorkout)
                    } label: {
                        HStack {
                            Label {
                                Text("Empty workout").foregroundStyle(Palette.ink)
                            } icon: {
                                RowIcon("plus")
                            }
                            Spacer(minLength: Space.s2)
                            Chevron()
                        }
                        .contentShape(.rect)
                    }
                    .listRowBackground(Palette.surface1)
                }
                if hasLibrary { library.listRowBackground(Palette.surface1) }
            }
        }
    }

    private var readyMade: some View {
        Button {
            newProgram = .readyMade
        } label: {
            HStack {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ready-made programs").foregroundStyle(Palette.ink)
                        Text("\(ReadyProgram.all.count), by what you want or have")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                } icon: {
                    RowIcon("books.vertical")
                }
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .contentShape(.rect)
        }
    }

    private var library: some View {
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
    }

    /// + in the bar, a menu of the ways to start a program, and the one place that
    /// offers an AI to a lifter who has none connected.
    var newProgramMenu: some View {
        Menu {
            Button("Find my program", systemImage: "wand.and.stars") { newProgram = .forMe }
            Button("Ready-made programs", systemImage: "books.vertical") { newProgram = .readyMade }
            if historyPlan != nil {
                Button("From your last 4 weeks", systemImage: "clock.arrow.circlepath") { newProgram = .fromHistory }
            }
            Button("Build it yourself", systemImage: "square.and.pencil") { newProgram = .build }
            if !programs.isEmpty {
                Button("Copy a program", systemImage: "doc.on.doc") { newProgram = .copy }
            }
            Button("Ask your AI", systemImage: "sparkles") { newProgram = .ask }
        } label: {
            Label("New program", systemImage: "plus").labelStyle(.iconOnly)
        }
    }

    /// "Test starts Monday" for one program about to start, or
    /// "1 running · 3 finished" once there are several.
    static func librarySummary(_ programs: [Program], now: Date = .now) -> String? {
        let active = programs.first { $0.status == .active }
        let finished = programs.count { !$0.isInUse }
        if let active, let calendar = active.calendar, !calendar.hasStarted(now: now), finished == 0 {
            return "\(active.name) starts \(calendar.firstDay.formatted(.dateTime.weekday(.wide)))"
        }
        guard programs.count > 1 else { return nil }
        guard let active else { return "\(finished) finished" }
        var parts = [active.calendar?.hasStarted(now: now) == false ? "1 starting" : "1 running"]
        if programs.contains(where: { $0.status == .waiting }) { parts.append("1 starting") }
        if finished > 0 { parts.append("\(finished) finished") }
        return parts.joined(separator: " · ")
    }
}

/// Nothing running or starting: two questions lead to a program, and a workout
/// can start without one. The other ways to a program are in the + menu. At
/// the largest text sizes the picture goes, so both buttons fit.
struct EmptyProgramCard: View {
    let onFind: () -> Void
    /// Nil while a workout is on.
    let onEmpty: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !typeSize.isAccessibilitySize {
                LiftScene("back-squat", light: TrailLight(at: .now), across: 0.6).frame(height: 132)
            }
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Get a program that fits").font(.topsetTitle3).foregroundStyle(Palette.ink)
                    Text("Two questions, then every lift, set and rep.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                CardButton("Find my program", action: onFind)
                if let onEmpty { CardButton("Empty workout", .tinted, systemImage: "plus", action: onEmpty) }
            }
            .padding(Space.s4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}
