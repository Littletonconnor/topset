import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A saved report by id, for a Home card or a notification to open.
public struct ReportLookupScreen: View {
    @Query private var matches: [SavedReport]

    public init(id: String) {
        _matches = Query(ReportQuery.report(id: id))
    }

    public var body: some View {
        if let report = matches.first {
            ReportScreen(report: report)
        } else {
            ContentUnavailableView("Check-in not found", systemImage: "doc.text.magnifyingglass")
                .background(Palette.bg)
        }
    }
}
