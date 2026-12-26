import Contracts
import DesignSystem
import Foundation
import SwiftUI

/// Am I sleeping enough? Last night's sleep against the lifter's own usual,
/// beside the week's nights, from Apple Health. Plain facts, never a score.
struct RecoveryWidget: View {
    let data: HomeData
    let onConnect: () -> Void

    var body: some View {
        PictureCard(height: 176, foot: 52, aside: 178, ink: TrailLight.night.ink) {
            if let minutes = data.lastNight?.sleep?.value ?? data.sleepWeek?.latest {
                PictureWords(label, Self.figures(minutes), detail: data.lastNight?.sleep?.note)
            } else {
                PictureAsk(
                    String(localized: "See your week of sleep"), button: String(localized: "Connect Health"),
                    action: onConnect)
            }
        } picture: {
            let week = data.sleepWeek
            NightWeek(
                week?.nights ?? Array(repeating: nil, count: 7), usual: week?.usual, letters: week?.letters ?? [])
        }
    }

    /// "Sleep last night", or the day of the newest night when last night's isn't in yet.
    private var label: String {
        guard data.lastNight?.sleep == nil, let day = data.sleepWeek?.latestDay else {
            return String(localized: "Sleep last night")
        }
        return String(localized: "Sleep on \(day)")
    }

    private static func figures(_ minutes: Double) -> [PictureWords.Figure] {
        let total = Int(minutes.rounded())
        return [.init("\(total / 60)", "h", isTight: true), .init("\(total % 60)", "m", isTight: true)]
    }

    /// "7h 40m".
    static func hours(_ minutes: Double) -> String {
        let total = Int(minutes.rounded())
        return "\(total / 60)h \(total % 60)m"
    }
}
