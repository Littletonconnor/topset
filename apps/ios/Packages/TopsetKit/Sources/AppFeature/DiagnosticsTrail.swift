import DesignSystem
import Store
import SwiftUI

extension View {
    /// Notes what was on screen as it changes, so a crash or runtime issue
    /// arrives with the steps before it: the app opening and closing, the tab,
    /// the sheet and whether a workout was open. Names only, never ids.
    func diagnosticsTrail(tab: AppTab, sheet: AppSheet?, workoutOpen: Bool) -> some View {
        modifier(DiagnosticsTrail(tab: tab, sheet: sheet, workoutOpen: workoutOpen))
    }
}

struct DiagnosticsTrail: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    let tab: AppTab
    let sheet: AppSheet?
    let workoutOpen: Bool
    /// The tabs shown since launch: a tab's first visit builds its screen, a later one only shows it again.
    @State private var visited: Set<AppTab> = []

    /// A page inside a tab: its name, which the code gives it, and its wait.
    private static let pageTimer = PageTimer { page, took in
        Diagnostics.timing(
            "page shown", area: "navigation", Wait(took, budget: Budget.hang),
            [
                "page": .name(page.rawValue),
                "low_power": .bool(ProcessInfo.processInfo.isLowPowerModeEnabled),
            ])
    }

    func body(content: Content) -> some View {
        content
            .environment(\.pageTimer, Self.pageTimer)
            .onChange(of: scenePhase, initial: true) {
                switch scenePhase {
                case .active:
                    visited.insert(tab)
                    Diagnostics.note("app opened", area: "app")
                case .background: Diagnostics.note("app backgrounded", area: "app")
                default: break
                }
            }
            .onChange(of: tab) {
                let watch = Stopwatch()
                let isFirst = visited.insert(tab).inserted
                // The next turn of the main thread comes once the tab's first screen is built and drawn.
                Task {
                    Diagnostics.timing(
                        "tab shown", area: "navigation", watch.wait(budget: Budget.hang),
                        [
                            "tab": .name("\(tab)"), "first_visit": .bool(isFirst),
                            "low_power": .bool(ProcessInfo.processInfo.isLowPowerModeEnabled),
                        ])
                }
            }
            .onChange(of: sheet) {
                if let sheet { Diagnostics.note("sheet shown", area: "navigation", ["sheet": .name(sheet.trailName)]) }
            }
            .onChange(of: workoutOpen) {
                if workoutOpen {
                    Diagnostics.note("workout opened", area: "workout")
                } else {
                    Diagnostics.note("workout closed", area: "workout")
                }
            }
    }
}

extension AppSheet {
    /// The sheet's name without its ids, for the crash-report trail.
    var trailName: String {
        switch self {
        case .review: "review"
        case .editProposal: "editProposal"
        case .exercise, .exerciseDay: "exercise"
        case .connectAI: "connectAI"
        case .connectApp: "connectApp"
        case .signIn: "signIn"
        case .aboutYou: "aboutYou"
        case .importHistory: "importHistory"
        case .importStopped: "importStopped"
        case .changeLog: "changeLog"
        case .report: "report"
        case .body: "body"
        case .gym: "gym"
        case .health: "health"
        case .addCardio: "addCardio"
        case .cardio: "cardio"
        case .whatsNext: "whatsNext"
        case .coach: "coach"
        case .bringUp: "bringUp"
        case .maxDay: "maxDay"
        case .goals: "goals"
        case .ownSets: "ownSets"
        case .maxSteps: "maxSteps"
        case .wayBack: "wayBack"
        case .weight: "weight"
        case .recap: "recap"
        case .firstMonth: "firstMonth"
        case .addFriends: "addFriends"
        case .friendInvite: "friendInvite"
        case .sharedProgram: "sharedProgram"
        case .challengeResult: "challengeResult"
        }
    }
}
