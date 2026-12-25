import CoreLocation
import Foundation
import HealthKit
import Store
import Training

// The way a run went, from the watch or app that recorded it. Read when its
// page opens and there is no route on the phone yet.
extension HealthService {
    /// The route Health holds for the time of `run`, kept on this phone once
    /// found. Nil when nothing recorded one, when its time is a guess, and
    /// until the lifter lets Topset read routes.
    public func route(of run: RunSummary) async -> RunRoute? {
        guard isAvailable, hasAsked, !run.isLoose, let seconds = run.seconds, seconds > 0 else { return nil }
        let time = DateInterval(start: run.startedAt, duration: seconds)
        guard let route = await Self.recordedRoute(during: time, in: store) else { return nil }
        RunRouteFiles().save(route, workoutID: run.workoutID, exerciseID: run.exerciseID)
        Diagnostics.note("route read from Health", area: "health", ["lines": .int(route.lines.count)])
        return route
    }

    /// Off the main actor: a route holds a place for every second.
    @concurrent
    private nonisolated static func recordedRoute(during time: DateInterval, in store: HKHealthStore) async
        -> RunRoute?
    {
        let during = HKQuery.predicateForSamples(withStart: time.start, end: time.end)
        let query = HKSampleQueryDescriptor(
            predicates: [.sample(type: HKSeriesType.workoutRoute(), predicate: during)],
            sortDescriptors: [SortDescriptor(\.startDate)])
        do {
            let found = try await query.result(for: store).compactMap { $0 as? HKWorkoutRoute }
            let recorded = found.map {
                RunRoute.Recorded(
                    app: $0.sourceRevision.source.bundleIdentifier,
                    time: DateInterval(start: $0.startDate, end: max($0.startDate, $0.endDate)))
            }
            var lines: [[RunTrack.Point]] = []
            for index in RunRoute.pieces(of: recorded, during: time) {
                var line: [RunTrack.Point] = []
                for try await place in HKWorkoutRouteQueryDescriptor(found[index]).results(for: store)
                where place.horizontalAccuracy <= RunTrack.worstAccuracy && time.contains(place.timestamp) {
                    line.append(
                        RunTrack.Point(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude))
                }
                lines.append(line)
            }
            return RunRoute(recorded: lines)
        } catch {
            // Not asked for routes yet, or the page closed meanwhile: neither is a fault.
            if (error as? HKError)?.code != .errorAuthorizationNotDetermined, !(error is CancellationError) {
                Diagnostics.report(error, area: "health.route")
            }
            return nil
        }
    }
}
