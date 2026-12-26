import Contracts
import DesignSystem
import Foundation
import SwiftUI
import Training

/// What did I beat? The newest record: the set, the lift, and how much more
/// it is than the best before it, with the lifter doing it at this hour. A
/// tap opens that lift.
struct RecordsWidget: View {
    let data: HomeData

    @Environment(\.skyTime) private var skyTime

    static let height: CGFloat = 176

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        PictureCard(height: Self.height, foot: 64, aside: 158, ink: light.ink) {
            if let record = data.latestRecord {
                PictureWords(label, [.init(Self.loadAndReps(record.setText))], detail: detail, isNews: isToday)
            } else {
                PictureAsk(String(localized: "Beat a past best and it stands here"))
            }
        } picture: {
            LiftScene(data.latestRecord?.exerciseID ?? "back-squat", light: light, across: 0.77, tallest: 152)
        }
    }

    /// "65 × 11 @ 8" and "65 × 11, 2 left" as "65 × 11".
    static func loadAndReps(_ setText: String) -> String {
        setText.components(separatedBy: " @ ")[0].components(separatedBy: ", ")[0]
    }

    private var isToday: Bool {
        data.latestRecord.map { Calendar.current.isDate($0.date, inSameDayAs: data.now) } ?? false
    }

    /// "New best today" on the day, on gold; after that "New best · Back Squat".
    var label: String {
        guard !isToday else { return String(localized: "New best today") }
        return String(localized: "New best · \(data.latestRecord?.name ?? "")")
    }

    /// "10 lb up since Nov 19", or the day it was set when there is nothing it was heavier than.
    /// On the day itself the label is the news, so the lift is named here: "Back Squat, 10 lb up".
    var detail: String? {
        guard let record = data.latestRecord else { return nil }
        let up = record.gain.map { loadLabel($0.pounds) }
        if isToday { return up.map { String(localized: "\(record.name), \($0) up") } ?? record.name }
        guard let up, let gain = record.gain else { return String(localized: "On \(record.dayText)") }
        return String(localized: "\(up) up since \(gain.since.formatted(.dateTime.month(.abbreviated).day()))")
    }
}
