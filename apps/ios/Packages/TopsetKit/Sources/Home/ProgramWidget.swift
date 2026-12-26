import Contracts
import DesignSystem
import Foundation
import SwiftUI

/// How far through am I? The week and what is left of it, over the block as
/// stacks of plates: one for every workout done. A tap opens the program.
struct ProgramWidget: View {
    let data: HomeData
    let onFind: () -> Void

    @Environment(\.skyTime) private var skyTime

    /// How much of the card a full stack takes, so it ends under two lines and a button.
    static let share: CGFloat = 0.26

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        PictureCard(height: 204, foot: 116, ink: light.ink) {
            if let program = data.program {
                PictureWords(program.name, Self.figures(program), detail: Self.detail(program))
            } else {
                PictureAsk(
                    String(localized: "Stack a plate for every workout"), button: String(localized: "Find my program"),
                    action: onFind)
            }
        } picture: {
            if let program = data.program, !program.done.isEmpty {
                BlockStacks(
                    done: program.done, planned: program.planned, easy: program.easyWeeks,
                    current: program.startsOn == nil && !program.isDone ? program.week : nil, light: light,
                    share: Self.share)
            } else {
                BlockStacks(
                    done: Array(repeating: 0, count: 8), planned: 4, easy: [], current: nil, light: light,
                    share: Self.share)
            }
        }
    }

    static func figures(_ program: HomeData.Program) -> [PictureWords.Figure] {
        if program.isDone { return [.init(String(localized: "Program done"))] }
        if program.startsOn != nil { return [.init("\(program.weeks)", String(localized: "weeks"))] }
        if program.isEasy { return [.init(String(localized: "Easy week"))] }
        return [.init(String(localized: "Week \(program.week)"), String(localized: "of \(program.weeks)"))]
    }

    /// "2 workouts left this week", "Starts Monday", or every workout of a finished program.
    static func detail(_ program: HomeData.Program) -> String? {
        if program.isDone {
            let done = program.done.reduce(0) { $0 + min($1, program.planned) }
            return String(localized: "\(done) of \(program.weeks * program.planned) workouts")
        }
        if let starts = program.startsOn {
            return String(localized: "Starts \(starts.formatted(.dateTime.weekday(.wide)))")
        }
        guard let left = program.leftThisWeek else { return nil }
        if left == 0 { return String(localized: "Every workout done this week") }
        return left == 1
            ? String(localized: "1 workout left this week") : String(localized: "\(left) workouts left this week")
    }
}
