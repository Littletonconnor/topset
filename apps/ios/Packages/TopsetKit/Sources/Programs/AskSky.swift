import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData

/// What stands at the top of Ask your AI: the very thing it is about. A day shows its lifts with a plate for every
/// set, a lift the bar loaded for it, a program a lifter for each day of its week.
struct AskSky: Equatable {
    var picture: HeaderPicture
    /// "Lower B" over Tuesday, "Tuesday" over a lift, a program's own name: what the title doesn't say.
    var eyebrow: String?

    /// Before the program is read, or with none behind the ask: a lifter who suits it.
    init(_ topic: AskTopic) {
        picture = .lifter(topic.liftID)
    }

    init(_ topic: AskTopic, in context: ModelContext) {
        self.init(topic)
        guard let program = topic.programID.flatMap({ Self.program($0, in: context) }), let plan = program.current?.plan
        else { return }
        switch topic {
        case .newProgram, .coachProgram, .session: break
        case .program, .checkIn:
            let days = plan.weekLifts.map(\.exerciseID)
            picture = days.count > 1 ? .days(days) : .lifter(days.first ?? topic.liftID)
            eyebrow = program.name
        case .day(let date, let dayKey, _, let dayName):
            let lifts = Self.lifts(dayKey, on: date, of: program, in: context)
            picture =
                lifts.count > 1
                ? .lifts(lifts.map { .init($0.exerciseID, sets: $0.sets) })
                : .lifter(lifts.first?.exerciseID ?? topic.liftID)
            eyebrow = dayName
        case .exercise(let date, let dayKey, _, let exerciseID):
            let lifts = Self.lifts(dayKey, on: date, of: program, in: context)
            let plates = lifts.first { $0.exerciseID == exerciseID }?.barPlates(gym: Profile(context: context).gym)
            picture = plates.map { .loaded(exerciseID, $0) } ?? .lifter(exerciseID)
            eyebrow = AskTopic.dayName(date).localizedCapitalized
        }
    }

    private static func program(_ id: String, in context: ModelContext) -> Program? {
        var descriptor = FetchDescriptor<Program>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// The day's lifts as that week's workout opens, or as planned on a week that rests it.
    private static func lifts(
        _ dayKey: String, on date: Date, of program: Program, in context: ModelContext
    ) -> [Prescription] {
        guard let day = program.current?.plan.days.first(where: { $0.dayKey == dayKey }) else { return [] }
        guard let calendar = program.calendar else { return day.prescriptions }
        let opened = ProgramBook(context: context)
            .opening([day], in: program, week: calendar.currentWeek(now: date))[dayKey]?.day.prescriptions
        return opened.flatMap { $0.isEmpty ? nil : $0 } ?? day.prescriptions
    }
}
