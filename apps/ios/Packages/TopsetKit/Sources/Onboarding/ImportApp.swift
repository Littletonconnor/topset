import Foundation
import HistoryFiles
import SwiftUI

/// An app Topset brings workouts in from: how to get its export out, in the
/// app's own words, and how to open it.
struct ImportApp: Identifiable {
    let source: HistoryFile.Source
    /// What to tap, with the app's own labels in bold; the last one ends in Topset.
    let steps: [LocalizedStringKey]
    /// The app's own link, which opens it at once when it answers to one.
    let link: String
    /// Its App Store page, whose button says Open for someone who has it.
    let storeID: String

    var id: HistoryFile.Source { source }

    var openURL: URL? { URL(string: "\(link)://") }
    var storeURL: URL? { URL(string: "https://apps.apple.com/app/id\(storeID)") }

    static let all = [
        ImportApp(
            source: .macroFactor,
            steps: [
                "**More**, then **Data Export**", "**Granular Export**, then **Workout Log**",
                "**Export**, then **Topset**",
            ], link: "macrofactor", storeID: "1553503471"),
        ImportApp(
            source: .strong,
            steps: ["Open **Settings**", "Tap **Export Strong Data**", "Choose **Topset**"],
            link: "strong", storeID: "464254577"),
        ImportApp(
            source: .hevy,
            steps: [
                "**Settings**, then **Export & Import Data**", "Tap **Export Workouts**", "Choose **Topset**",
            ], link: "hevy", storeID: "1458862350"),
        ImportApp(
            source: .fitbod,
            steps: ["Open **Settings**", "Tap **Export Workout Data**", "Choose **Topset**"],
            link: "fitbod", storeID: "1041517543"),
    ]
}
