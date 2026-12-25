import SwiftUI

/// The fit check that heads every program review: days, time, equipment, every
/// limit, sets a week, muscles to bring up and new lifts. What to fix comes
/// first, then what to know, and everything that fits folds into one line. A
/// row to fix has its one fix under it, as a button where the review can make
/// the change; the footer says the program can still start as is.
public struct FitCheckCard: View {
    /// As the fit check names it: "ok", "fix" or "note".
    public enum Status: String, Sendable {
        case ok
        case fix
        case note
    }

    public struct Row: Hashable, Sendable, Identifiable {
        let title: String
        let detail: String
        let fix: String?
        let status: Status
        public var id: String { title }

        /// - Parameter status: the fit check's status; an unknown one reads as a note.
        public init(_ title: String, detail: String, status: String, fix: String? = nil) {
            self.init(title, detail: detail, status: Status(rawValue: status) ?? .note, fix: fix)
        }

        public init(_ title: String, detail: String, status: Status, fix: String? = nil) {
            self.title = title
            self.detail = detail
            self.status = status
            self.fix = fix
        }
    }

    private let rows: [Row]
    private let shown: [Int]
    private let fitting: [Row]
    private let toFix: Int
    private let asIs: LocalizedStringKey
    private let onFix: (Int) -> (() -> Void)?

    /// - Parameters:
    ///   - asIs: under the rows when something is left to fix: the review's main action still works.
    ///   - onFix: what the button of the row at this place does; nil shows the fix as text.
    public init(
        rows: [Row], asIs: LocalizedStringKey = "You can still start it as is.",
        onFix: @escaping (Int) -> (() -> Void)? = { _ in nil }
    ) {
        self.rows = rows
        self.asIs = asIs
        self.onFix = onFix
        shown = Self.shown(rows)
        fitting = rows.filter { $0.status == .ok }
        toFix = rows.filter { $0.status == .fix }.count
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Fit check").font(.topsetTitle3).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Text(verbatim: headline).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(shown, id: \.self) { index in
                    if index != shown.first { divider }
                    FitCheckRow(rows[index], onFix: onFix(index)).padding(.horizontal, Space.s4)
                }
                if !fitting.isEmpty {
                    if !shown.isEmpty { divider }
                    FitCheckFold(fitting).padding(.horizontal, Space.s4)
                }
            }
            .cardSurface()
            if toFix > 0 {
                Text(asIs)
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
        }
    }

    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
    }

    /// The places of the rows on show: the ones to fix, then the notes. The rest fit.
    public static func shown(_ rows: [Row]) -> [Int] {
        rows.indices.filter { rows[$0].status == .fix } + rows.indices.filter { rows[$0].status == .note }
    }

    /// "Days, time and equipment fit", for two or more rows.
    static func fits(_ rows: [Row]) -> String {
        let names = rows.enumerated().map { index, row in
            index == 0 ? row.title : row.title.prefix(1).lowercased() + row.title.dropFirst()
        }
        return String(localized: "\(names.formatted(.list(type: .and))) fit")
    }

    private var headline: String {
        toFix == 0 ? "Fits your week" : "\(toFix) \(toFix == 1 ? "thing" : "things") to fix"
    }
}

/// Everything that fits in one line, which opens to what each check found. One
/// row is as short as its line, so it shows as it is. In a card or a list.
public struct FitCheckFold: View {
    private let rows: [FitCheckCard.Row]
    private let line: String

    /// - Parameter rows: the rows that fit, in the fit check's order.
    public init(_ rows: [FitCheckCard.Row]) {
        self.rows = rows
        line = rows.count > 1 ? FitCheckCard.fits(rows) : ""
    }

    public var body: some View {
        if let only = rows.first, rows.count == 1 {
            FitCheckRow(only)
        } else {
            DisclosureGroup {
                ForEach(rows) { FitCheckRow($0) }
            } label: {
                Label {
                    Text(verbatim: line).font(.topsetCallout).foregroundStyle(Palette.ink)
                } icon: {
                    Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.statusUp)
                }
                .multilineTextAlignment(.leading)
            }
            .frame(minHeight: HitTarget.min)
            .padding(.vertical, Space.s1)
        }
    }
}

/// One fit check row: what it checks, what it found, the fix when there is
/// one, and a check or a mark to fix in a fixed frame. In a card or a list.
public struct FitCheckRow: View {
    private let row: FitCheckCard.Row
    private let onFix: (() -> Void)?

    /// - Parameter onFix: makes the row's fix; nil shows it as text.
    public init(_ row: FitCheckCard.Row, onFix: (() -> Void)? = nil) {
        self.row = row
        self.onFix = onFix
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: row.title).font(.topsetCallout).foregroundStyle(Palette.ink)
                Text(verbatim: row.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                if let fix = row.fix, let onFix {
                    Button(action: onFix) { Text(verbatim: fix) }.buttonStyle(.pill).padding(.top, Space.s1)
                } else if let fix = row.fix {
                    Text(verbatim: fix).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            mark
        }
        .frame(maxWidth: .infinity, minHeight: HitTarget.min, alignment: .leading)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(verbatim: value))
    }

    private var value: String {
        switch row.status {
        case .ok: String(localized: "Fits")
        case .fix: String(localized: "To fix")
        case .note: ""
        }
    }

    @ViewBuilder private var mark: some View {
        switch row.status {
        case .ok:
            Image(systemName: "checkmark")
                .fontWeight(.semibold)
                .foregroundStyle(Palette.statusUp)
                .inFixedShape()
                .frame(width: 24)
                .accessibilityHidden(true)
        case .fix:
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(Palette.attention)
                .inFixedShape()
                .frame(width: 24)
                .accessibilityHidden(true)
        case .note:
            Color.clear.frame(width: 24, height: 1).accessibilityHidden(true)
        }
    }
}
