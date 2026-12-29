import DesignSystem
import Foundation
import Store
import SwiftUI

/// The pages that open from the tab.
extension ProgramsScreen {
    @ViewBuilder
    func destination(_ path: ProgramsPath) -> some View {
        switch path {
        case .library:
            LibraryScreen(onCopy: { copying = $0 }, onRunAgain: { runningAgain = $0 }, onDelete: delete)
        case .changeLog:
            ChangeLogScreen(
                onReview: { onRoute(.review(proposalID: $0)) },
                onStart: { newProgram = $0 })
        case .together: togetherPage()
        case .cardioTarget:
            CardioTargetScreen(onStart: { onRoute(.trackRun) }, onRemove: offerTarget)
        case .phase(let opened): programScreen(opened.program, startWeek: opened.week)
        case .versions(let program): ProgramVersionsScreen(program: program)
        }
    }

    /// Undo for the weekly cardio target just removed.
    private func offerTarget(_ old: Int) {
        toast = .undo(String(localized: "Weekly target removed")) {
            UserDefaults.standard.set(old, forKey: CardioTargetWeek.key)
        }
    }

    /// Debug builds launched with -TopsetScreen programs-<page> open that page.
    func openTour() {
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
}
