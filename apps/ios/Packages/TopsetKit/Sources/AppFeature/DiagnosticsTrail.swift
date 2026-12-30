import DesignSystem
import Store
import SwiftUI

extension View {
    /// Notes what was on screen as it changes, so a crash or runtime issue
    /// arrives with the steps before it: the app opening and closing, the tab,
    /// the sheet and what covers the tabs. Each is timed until it is drawn, and
    /// `SlowWatch` hears which one to name when the screen freezes. Names only, never ids.
    func diagnosticsTrail(tab: AppTab, sheet: AppSheet?, cover: TrailCover?) -> some View {
        modifier(DiagnosticsTrail(tab: tab, sheet: sheet, cover: cover))
    }
}

/// What can cover the tabs.
enum TrailCover: String { case workout, run, practice }

struct DiagnosticsTrail: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    let tab: AppTab
    let sheet: AppSheet?
    let cover: TrailCover?
    /// The tabs shown since launch: a tab's first visit builds its screen, a later one only shows it again.
    @State private var visited: Set<AppTab> = []
    /// The sheets opened since launch, by name: the first of each builds what later ones reuse.
    @State private var opened: Set<String> = []

    /// What a slow report says the lifter was looking at, before any page open inside the tab.
    private var place: SlowWatch.Place { .init(tab: "\(tab)", over: cover?.rawValue ?? sheet?.trailName) }

    /// Pages inside a tab say when they are drawn and which one is open. One for the whole app: a new
    /// one each time this runs would draw every screen that reads it again.
    private static let pageTimer = PageTimer(
        shown: { page, took in
            Diagnostics.timing(
                "page shown", area: "navigation", Wait(took, budget: Budget.hang),
                ["page": .name(page.rawValue)].merging(PhoneStrain.now) { mine, _ in mine })
        },
        opened: { SlowWatch.current.opened($0.rawValue) },
        closed: { SlowWatch.current.closed($0.rawValue) },
        // The next turn of the main thread comes once Today's answers are drawn.
        todayReady: { took in
            let ready = Date.now
            Task { @MainActor in
                LaunchWait.current.finish(ready: ready, took: took)
                PerfProbe.mark("today_shown")
            }
        })

    func body(content: Content) -> some View {
        content
            .environment(\.pageTimer, Self.pageTimer)
            .onChange(of: scenePhase, initial: true) {
                switch scenePhase {
                case .active:
                    visited.insert(tab)
                    SlowWatch.current.look(at: place)
                    Diagnostics.note("app opened", area: "app")
                case .background:
                    SlowWatch.current.lookAway()
                    LaunchWait.current.leave()
                    Diagnostics.note("app backgrounded", area: "app")
                default: SlowWatch.current.lookAway()
                }
            }
            .onChange(of: place) {
                if scenePhase == .active { SlowWatch.current.look(at: place) }
            }
            .onChange(of: tab) {
                // Today, if it was still on its way, is no longer what the lifter waits for.
                LaunchWait.current.forget()
                let watch = Stopwatch()
                let isFirst = visited.insert(tab).inserted
                // The next turn of the main thread comes once the tab's first screen is built and drawn.
                Task {
                    Diagnostics.timing(
                        "tab shown", area: "navigation", watch.wait(budget: Budget.hang),
                        ["tab": .name("\(tab)"), "first_visit": .bool(isFirst)]
                            .merging(PhoneStrain.now) { mine, _ in mine })
                }
            }
            .onChange(of: sheet) {
                guard let sheet else { return }
                let watch = Stopwatch()
                let isFirst = opened.insert(sheet.trailName).inserted
                Task {
                    Diagnostics.timing(
                        "sheet shown", area: "navigation", watch.wait(budget: Budget.hang),
                        ["sheet": .name(sheet.trailName), "first_visit": .bool(isFirst)].merging(PhoneStrain.now) {
                            mine, _ in mine
                        })
                }
            }
            .onChange(of: cover == .workout) { _, isOpen in
                guard isOpen else {
                    Diagnostics.note("workout closed", area: "workout")
                    return
                }
                let watch = Stopwatch()
                Task {
                    Diagnostics.timing(
                        "workout opened", area: "workout", watch.wait(budget: Budget.openWorkout), PhoneStrain.now)
                }
            }
    }
}

extension AppTabs {
    /// What covers the tabs, for the trail.
    var cover: TrailCover? {
        if workout != nil { return .workout }
        if runShown { return .run }
        return practice == nil ? nil : .practice
    }
}

extension AppSheet {
    /// The sheet's name without its ids, for the crash-report trail.
    var trailName: String {
        switch self {
        case .review: "review"
        case .editProposal: "editProposal"
        case .exercise: "exercise"
        case .connectAI: "connectAI"
        case .connectApp: "connectApp"
        case .signIn, .signInFor: "signIn"
        case .aboutYou: "aboutYou"
        case .importHistory: "importHistory"
        case .importStopped: "importStopped"
        case .changeLog: "changeLog"
        case .gym: "gym"
        case .health: "health"
        case .addCardio: "addCardio"
        case .cardio: "cardio"
        case .week: "week"
        case .bringUp: "bringUp"
        case .maxDay: "maxDay"
        case .ownSets: "ownSets"
        case .maxSteps: "maxSteps"
        case .wayBack: "wayBack"
        case .weight: "weight"
        case .hiit: "hiit"
        case .firstMonth: "firstMonth"
        case .addFriends: "addFriends"
        case .friendInvite: "friendInvite"
        case .sharedProgram: "sharedProgram"
        case .workoutSender: "workoutSender"
        case .challengeResult: "challengeResult"
        }
    }
}
