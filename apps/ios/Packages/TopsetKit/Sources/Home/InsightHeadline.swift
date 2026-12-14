import Contracts
import DesignSystem
import SwiftUI

/// Each of the five kinds a lifter sees has one word, one mark and one colour,
/// so a glance tells a next step from a heads up without reading.
extension InsightRecord.Kind {
    var title: String {
        switch self {
        case .nextStep: String(localized: "Next step")
        case .headsUp: String(localized: "Heads up")
        case .win: String(localized: "Win")
        case .yourNumbers: String(localized: "Your numbers")
        case .ask: String(localized: "Ask")
        }
    }

    var systemImage: String {
        switch self {
        case .nextStep: "arrow.forward.circle.fill"
        case .headsUp: "exclamationmark.circle.fill"
        case .win: "checkmark.seal.fill"
        case .yourNumbers: "chart.line.uptrend.xyaxis"
        case .ask: "questionmark.bubble.fill"
        }
    }

    var tint: Color {
        switch self {
        case .nextStep: Palette.accentText
        case .headsUp: Palette.attention
        case .win: Palette.statusUp
        case .yourNumbers: Palette.dataSleep
        case .ask: Palette.ink2
        }
    }
}

/// The headline with every number Topset computed set in bold, and in the
/// kind's colour when one is given, so the lifter sees which parts are their
/// own data.
enum InsightHeadline {
    static func text(_ headline: String, figures: [InsightFigureRecord], tint: Color? = nil) -> AttributedString {
        var text = AttributedString(headline)
        let numbers = figures.flatMap { [$0.display, $0.changeDisplay].compactMap(\.self) }
        for number in numbers where !number.isEmpty {
            var searchStart = text.startIndex
            while let range = text[searchStart...].range(of: number) {
                text[range].inlinePresentationIntent = .stronglyEmphasized
                if let tint { text[range].foregroundColor = tint }
                searchStart = range.upperBound
            }
        }
        return text
    }
}
