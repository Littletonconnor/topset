import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Short on time: the times today's workout can be cut to, and the one picked.
struct ShortTime {
    let choices: [Int]
    /// Nil for the full workout.
    let minutes: Int?
    let pick: (Int?) -> Void
}

/// Short on time in Today's ⋯: a native menu of times. The card shows what stays as soon as one is picked.
struct ShortTimeMenu: View {
    let time: ShortTime

    var body: some View {
        Menu("Short on time", systemImage: "clock") {
            Picker(
                "How long do you have?",
                selection: Binding(get: { time.minutes }, set: { minutes in time.pick(minutes) })
            ) {
                Text("Full workout").tag(Int?.none)
                ForEach(time.choices, id: \.self) { Text("\($0) min").tag(Int?.some($0)) }
            }
            .pickerStyle(.inline)
        }
    }
}

/// What Today knows of a short day: the times on offer, the one picked and the workout it leaves.
struct ShortState {
    /// A time picked for one workout on one day, so tomorrow is whole again.
    struct Pick: Codable, Equatable {
        static let key = "home.shortPick"

        let minutes: Int
        let dayKey: String
        /// "2026-12-24", the day it was picked on.
        let on: String

        var kept: Data? { Diagnostics.attempt { try JSONEncoder().encode(self) } }

        /// The pick as it was kept on this phone; nil when there is none.
        static func from(_ data: Data?) -> Pick? {
            data.flatMap { data in Diagnostics.attempt { try JSONDecoder().decode(Pick.self, from: data) } }
        }
    }

    var choices: [Int] = []
    var pick: Pick?
    var workout: ShortWorkout?

    /// Works out the times and the shorter day for the workout to come, nil when there is none to do today.
    mutating func arrange(_ day: ProgramDay?, on date: String, focus: [String]) {
        guard let day else {
            (choices, workout) = ([], nil)
            return
        }
        choices = ShortWorkout.choices(for: day)
        guard let pick, pick.dayKey == day.dayKey, pick.on == date, choices.contains(pick.minutes) else {
            workout = nil
            return
        }
        workout = ShortWorkout(day, minutes: pick.minutes, focus: focus)
    }
}

extension HomeScreen {
    /// Nil on a day with nothing to start, or one that is short already.
    var shortTime: ShortTime? {
        guard !short.choices.isEmpty else { return nil }
        return ShortTime(choices: short.choices, minutes: short.workout?.minutes) { minutes in
            Motion.animate(.layout) {
                short.pick = minutes.flatMap { minutes in
                    opening.map {
                        .init(minutes: minutes, dayKey: $0.day.dayKey, on: LocalDate.string(for: now))
                    }
                }
                shortPick = short.pick?.kept
                arrangeShort()
            }
        }
    }

    /// Again each time the workout to come or the pick changes.
    func arrangeShort() {
        if short.pick == nil { short.pick = ShortState.Pick.from(shortPick) }
        if ScreenTour.current == "home-short", short.pick == nil, let day = opening?.day {
            short.pick = .init(minutes: 25, dayKey: day.dayKey, on: LocalDate.string(for: now))
        }
        short.arrange(
            // Two sets of each lift is short already.
            today.canBeShort && opening?.isEasy != true ? opening?.day : nil, on: LocalDate.string(for: now),
            focus: activeProgram?.current?.plan.focus ?? [])
    }
}

extension HomeToday {
    /// A workout to do today, which can be cut to the time there is.
    var canBeShort: Bool {
        switch self {
        case .today, .upNext, .again, .back: true
        default: false
        }
    }
}
