import SwiftUI
import UniformTypeIdentifiers

/// The two files Export makes. The spreadsheet comes first: it opens in
/// Numbers, Excel and Google Sheets, and Import reads it back.
enum ExportFormat: String, CaseIterable, Identifiable {
    case spreadsheet
    case everything

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .spreadsheet: "Spreadsheet"
        case .everything: "Everything"
        }
    }

    var detail: LocalizedStringKey {
        switch self {
        case .spreadsheet: "CSV · one row per set · Numbers, Excel, Google Sheets"
        case .everything: "JSON · sets, programs, notes and check-ins"
        }
    }

    var footer: LocalizedStringKey {
        switch self {
        case .spreadsheet: "One row per set. Import reads it back, in Topset or another app."
        case .everything: "Programs, gyms and your exercises always come along, so the file reads on its own."
        }
    }

    var symbol: String {
        switch self {
        case .spreadsheet: "tablecells"
        case .everything: "list.bullet"
        }
    }

    var fileExtension: String {
        switch self {
        case .spreadsheet: "csv"
        case .everything: "json"
        }
    }

    var contentType: UTType {
        switch self {
        case .spreadsheet: .commaSeparatedText
        case .everything: .json
        }
    }
}
