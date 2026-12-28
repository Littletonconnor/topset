import DesignSystem
import Foundation

/// The day and time each tab shows, held still between openings so a tap
/// doesn't change what a tab reads. Each tab has its own, because a tab is
/// built again when its time moves: back in the app, all four at once held the
/// screen still.
struct TabTimes {
    /// What the pictures take their light from. Every one is drawn again when
    /// it moves, so it moves only with the light and the day.
    private(set) var sky: Date
    private let began: Date
    private var moved: [AppTab: Date] = [:]

    init(_ now: Date = .now) {
        sky = now
        began = now
    }

    subscript(tab: AppTab) -> Date { moved[tab] ?? began }

    /// The tabs to bring up to date, `front` first. None within the same minute, so launch builds them once.
    func old(at now: Date, front: AppTab, calendar: Calendar = .current) -> [AppTab] {
        ([front] + AppTab.allCases.filter { $0 != front }).filter {
            now.timeIntervalSince(self[$0]) > 60 || !calendar.isDate(now, inSameDayAs: self[$0])
        }
    }

    mutating func move(_ tab: AppTab, to now: Date) { moved[tab] = now }

    mutating func moveSky(to now: Date, calendar: Calendar = .current) {
        guard
            TrailLight(at: now, calendar: calendar) != TrailLight(at: sky, calendar: calendar)
                || !calendar.isDate(now, inSameDayAs: sky)
        else { return }
        sky = now
    }
}
