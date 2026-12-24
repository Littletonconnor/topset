import SwiftUI

/// The fit check that heads every program review: one row each for days,
/// time, equipment, every limit, sets a week, muscles to bring up and new
/// lifts. A row to fix has its one fix under it, as a button where the review
/// can make the change; the footer says the program can still start as is.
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
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                    FitCheckRow(row, onFix: onFix(index)).padding(.horizontal, Space.s4)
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

    private var headline: String {
        toFix == 0 ? "Fits your week" : "\(toFix) \(toFix == 1 ? "thing" : "things") to fix"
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
                .frame(width: 24)
                .accessibilityHidden(true)
        case .fix:
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(Palette.attention)
                .frame(width: 24)
                .accessibilityHidden(true)
        case .note:
            Color.clear.frame(width: 24, height: 1).accessibilityHidden(true)
        }
    }
}
