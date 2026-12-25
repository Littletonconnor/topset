import DesignSystem
import HistoryFiles
import Store
import SwiftUI

/// The letters of the app a file came from on a plain tile: "MF" for
/// MacroFactor. Letters, never the other app's logo.
struct ImportSourceTile: View {
    /// A row's tile.
    static let side: CGFloat = 36

    let letters: String
    var size: CGFloat

    init(_ source: HistoryFile.Source, size: CGFloat = Self.side) {
        letters = Self.letters(source)
        self.size = size
    }

    var body: some View {
        Text(verbatim: letters)
            .font(.topsetFootnote.weight(.bold))
            .foregroundStyle(Palette.ink)
            .minimumScaleFactor(0.6)
            .frame(width: size, height: size)
            .background(Palette.surface3, in: .rect(cornerRadius: size * 0.27))
            .accessibilityHidden(true)
    }

    static func letters(_ source: HistoryFile.Source) -> String {
        switch source {
        case .macroFactor: "MF"
        case .strong: "S"
        case .hevy: "H"
        case .fitbod: "F"
        case .csv: "CSV"
        case .pictures: "SS"
        }
    }
}
