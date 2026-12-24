import DesignSystem
import Store
import SwiftUI

/// Start a challenge as the guide shows it: the same sheet, over the practice
/// friends, with the guide's card. Its button closes the sheet and sends nothing.
public struct PracticeRaceSheet: View {
    private let sync: SyncService

    /// - Parameter sync: the practice stage's, which sends nothing.
    public init(sync: SyncService) {
        self.sync = sync
    }

    public var body: some View {
        RaceStartSheet(start: RaceStart(), sync: sync).guideCardInSheet()
    }
}
