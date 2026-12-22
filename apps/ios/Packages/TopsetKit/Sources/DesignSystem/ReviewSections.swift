import SwiftUI

/// The body every review shares, under its header: changes by day, weekly
/// sets per muscle against the range, then what's worth a look. Your edits,
/// an AI's draft and a version in the change log all draw it.
public struct ReviewSections: View {
    public struct Change: Hashable, Sendable, Identifiable {
        public let id: String
        let kind: ExerciseChangeRow.Kind
        let exerciseID: String
        let name: String
        let before: String?
        let after: String
        let note: String?
        let tag: String?
        let tagIsYours: Bool

        public init(
            id: String, kind: ExerciseChangeRow.Kind, exerciseID: String, name: String, before: String?,
            after: String, note: String? = nil, tag: String? = nil, tagIsYours: Bool = false
        ) {
            self.id = id
            self.kind = kind
            self.exerciseID = exerciseID
            self.name = name
            self.before = before
            self.after = after
            self.note = note
            self.tag = tag
            self.tagIsYours = tagIsYours
        }
    }

    public struct Day: Hashable, Sendable, Identifiable {
        public let id: String
        let title: String
        let side: String
        let unchanged: Int
        let changes: [Change]

        public init(id: String, title: String, side: String, unchanged: Int, changes: [Change]) {
            self.id = id
            self.title = title
            self.side = side
            self.unchanged = unchanged
            self.changes = changes
        }
    }

    /// A change to the whole plan: "Length", "8 weeks", "6 weeks".
    public struct Line: Hashable, Sendable, Identifiable {
        let label: String
        let before: String
        let after: String
        public var id: String { label }

        public init(_ label: String, before: String, after: String) {
            self.label = label
            self.before = before
            self.after = after
        }
    }

    public struct Warning: Hashable, Sendable, Identifiable {
        let title: String
        let detail: String
        public var id: String { title }

        public init(_ title: String, detail: String) {
            self.title = title
            self.detail = detail
        }
    }

    private let lines: [Line]
    private let days: [Day]
    private let volume: [VolumeRangeBars.Row]
    private let warnings: [Warning]
    private let clear: String?
    private let comparesVolume: Bool

    /// - Parameters:
    ///   - clear: said when nothing is worth a look, for an AI's draft.
    ///   - comparesVolume: false for a new program, which has no before to compare with.
    public init(
        lines: [Line], days: [Day], volume: [VolumeRangeBars.Row],
        warnings: [Warning], clear: String? = nil, comparesVolume: Bool = true
    ) {
        self.comparesVolume = comparesVolume
        self.lines = lines
        self.days = days
        self.volume = volume
        self.warnings = warnings
        self.clear = clear
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s6) {
            if !lines.isEmpty {
                section("Program", side: lines.count == 1 ? "1 change" : "\(lines.count) changes") {
                    VStack(spacing: 0) {
                        ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                            if index > 0 { Divider().overlay(Palette.separator) }
                            lineRow(line)
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .cardSurface()
                }
            }
            ForEach(days) { day in
                ReviewDayCard(day.title, side: day.side, unchanged: day.unchanged) {
                    ForEach(day.changes) { change in
                        ExerciseChangeRow(
                            change.kind, exerciseID: change.exerciseID, name: change.name, before: change.before,
                            after: change.after, note: change.note, tag: change.tag, tagIsYours: change.tagIsYours)
                    }
                }
            }
            if !volume.isEmpty {
                section("Sets per muscle", side: comparesVolume ? "Changed only" : nil, info: .weeklySets) {
                    VolumeRangeBars(volume)
                }
            }
            if !warnings.isEmpty {
                section("Worth a look") {
                    VStack(spacing: Space.s2) {
                        ForEach(warnings) { ReviewNotice(.warning, title: $0.title, detail: $0.detail) }
                    }
                }
            } else if let clear {
                ReviewNotice(.clear, title: clear)
            }
        }
    }

    /// What changes on top, the old value struck through and the new one
    /// under it, so a long value wraps instead of squeezing the label.
    private func lineRow(_ line: Line) -> some View {
        let before = Text(verbatim: line.before).strikethrough().foregroundStyle(Palette.ink2)
        let after = Text(verbatim: line.after).fontWeight(.bold).foregroundStyle(Palette.ink)
        return VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: line.label).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text("\(before) → \(after)")
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .foregroundStyle(Palette.ink2)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .padding(.vertical, Space.s2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(line.label): \(line.before), now \(line.after)"))
    }

    private func section(
        _ title: LocalizedStringKey, side: LocalizedStringKey? = nil, info: InfoTopic? = nil,
        @ViewBuilder content: () -> some View
    )
        -> some View
    {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                if let side { Text(side).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
                if let info { InfoButton(info) }
            }
            content()
        }
    }
}
