import Contracts
import Foundation
import SwiftData
import Training

/// runner's cardio.
extension DemoSeed {
    /// 12 weeks of cardio up to today: a bike ride that speeds up on Mondays, a spin class on
    /// Wednesdays, an outdoor run that grows on
    /// Saturdays, a shorter one on Tuesdays and two treadmill walks most
    /// Thursdays, with one week off. Each mile run is a split. The steps go back further.
    static func logRuns(in context: ModelContext, at now: Date) {
        StepDaysFile().write(steps(at: now))
        let log = WorkoutLog(context: context)
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        for week in 0..<12 where week != 7 {
            let faster = Double(week) * 3
            var outings = [
                RunnerOuting(id: RunExercises.outdoor, day: 1, miles: 3.1, mile: 575 - faster),
                RunnerOuting(id: RunExercises.outdoor, day: 5, miles: 4 + Double(week) * 0.4, mile: 590 - faster),
            ]
            if !week.isMultiple(of: 3) {
                outings.append(RunnerOuting(id: RunExercises.treadmillWalk, day: 3, miles: 1.5, mile: 1080))
                outings.append(
                    RunnerOuting(id: RunExercises.treadmillWalk, day: 3, miles: 0.6, mile: 1140, hour: 8))
            }
            for outing in outings {
                let offset = DateComponents(day: (week - 11) * 7 + outing.day, hour: outing.hour)
                guard let start = Calendar.iso.date(byAdding: offset, to: monday), start < now else { continue }
                log.logRun(
                    RunEntry(
                        exerciseID: outing.id, startedAt: start, metres: outing.miles * RunUnit.mi.metres,
                        seconds: (outing.miles * outing.mile).rounded(),
                        detail: detail(miles: outing.miles, mile: outing.mile, bpm: outing.mile > 900 ? 104 : 148),
                        route: outing.id == RunExercises.outdoor ? loop(miles: outing.miles) : nil))
            }
            // Mondays: 40 minutes on the bike, a little faster most weeks.
            let ride = DateComponents(day: (week - 11) * 7, hour: 7, minute: week)
            if let start = Calendar.iso.date(byAdding: ride, to: monday), start < now {
                let mph = 11.8 + Double(week) * 0.15 - (week.isMultiple(of: 4) ? 0.3 : 0)
                log.logRun(
                    RunEntry(
                        exerciseID: "stationary-bike", startedAt: start, metres: mph * 2 / 3 * RunUnit.mi.metres,
                        seconds: 2400,
                        detail: RunDetailRecord(
                            avgBpm: 149 - week / 2, maxBpm: 168, elevationGainM: nil, effort: "moderate",
                            zoneSeconds: [180, 540, 1080, 540, 60], splits: [])))
            }
            // Wednesdays: a spin class of 45 minutes, with time in every zone.
            let spin = DateComponents(day: (week - 11) * 7 + 2, hour: 18, minute: week)
            guard let start = Calendar.iso.date(byAdding: spin, to: monday), start < now else { continue }
            log.logRun(
                RunEntry(
                    exerciseID: "spin-bike", startedAt: start, metres: 0, seconds: 2700,
                    detail: RunDetailRecord(
                        avgBpm: 146, maxBpm: 171, elevationGainM: nil,
                        effort: week.isMultiple(of: 2) ? "hard" : "moderate",
                        zoneSeconds: [120, 360, 1020, 960, 240], splits: [])))
        }
    }

    /// Two and a half years of steps: more in summer and at weekends, and a little more each year.
    private static func steps(at now: Date) -> [String: Int] {
        let today = LocalDate.string(for: now)
        let days = (0..<900).map { back in
            let day = Double(back)
            let season = 900 * cos((day - 170) / 365 * 2 * Double.pi)
            let weekday = back % 7 < 2 ? 1400.0 : 0
            let wobble = Double((back * 7919) % 2600) - 1300
            return (LocalDay.adding(-back, to: today), Int(8200 - day * 1.6 + season + weekday + wobble))
        }
        return Dictionary(uniqueKeysWithValues: days)
    }

    /// A bent loop of about this length in Golden Gate Park.
    private static func loop(miles: Double) -> RunRoute? {
        let around = miles * RunUnit.mi.metres / 111_195 / (2 * Double.pi)
        let line = (0...240).map { step in
            let angle = Double(step) / 240 * 2 * Double.pi
            let reach = around * (1 + 0.18 * sin(3 * angle) + 0.07 * cos(7 * angle))
            return RunTrack.Point(
                latitude: 37.7694 + reach * 0.6 * sin(angle), longitude: -122.4762 - reach * 1.6 * cos(angle))
        }
        return RunRoute(lines: [line])
    }

    /// One of runner's runs or walks: the exercise, the day after Monday, how
    /// far, the seconds each mile takes and the hour it starts.
    private struct RunnerOuting {
        let id: String
        let day: Int
        let miles: Double
        let mile: Double
        var hour = 18
    }

    /// Whole miles as splits that speed up a little, then what is left over.
    private static func detail(miles: Double, mile: Double, bpm: Int) -> RunDetailRecord {
        let whole = Int(miles)
        var splits = (0..<whole).map { index in
            RunDetailRecord.Split(
                meters: RunUnit.mi.metres, seconds: Int(mile) + (whole - 1) * 4 - index * 8, avgBpm: bpm + index * 2)
        }
        let rest = miles - Double(whole)
        if rest > 0.05 {
            splits.append(.init(meters: rest * RunUnit.mi.metres, seconds: Int(rest * mile), avgBpm: bpm + 6))
        }
        let steps = mile > 900 ? Int(miles * 2100) : nil
        return RunDetailRecord(
            avgBpm: bpm + 3, maxBpm: bpm + 21, elevationGainM: nil, steps: steps, splits: splits)
    }
}
