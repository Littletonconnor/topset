import DesignSystem
import Store
import SwiftUI

/// A program and its versions as a timeline: the name, its state and week,
/// then each change with its author's avatar on a rail, newest on top.
struct TimelineCard: View {
    let program: Program
    let rows: [ProgramTimeline.Row]
    /// A "this week only" row was tapped: its change log entry's id.
    let onWeek: (String) -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: Space.s2) {
                HStack(spacing: Space.s2) {
                    Text(verbatim: program.name).font(.topsetTitle3).foregroundStyle(Palette.ink)
                    Spacer(minLength: Space.s2)
                    Badge(verbatim: status, prominent: program.status == .active)
                }
                Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .padding(Space.s4)
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                Divider().overlay(Palette.separator).padding(.leading, index == 0 ? 0 : 66)
                link(row, last: index == rows.count - 1)
            }
        }
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }

    @ViewBuilder
    private func link(_ row: ProgramTimeline.Row, last: Bool) -> some View {
        switch row.target {
        case .version(let number):
            NavigationLink(value: ChangeLogStep.version(programID: program.id, number: number)) {
                TimelineRow(row: row, last: last, chevron: true)
            }
            .buttonStyle(.plain)
        case .week(let entryID):
            Button {
                onWeek(entryID)
            } label: {
                TimelineRow(row: row, last: last, chevron: false)
            }
            .buttonStyle(.plain)
            .disabled(!row.canUndo)
        }
    }

    private var status: String {
        switch program.status {
        case .active: "Running"
        case .inactive: "Replaced"
        case .ended: "Ended"
        }
    }

    private var detail: String {
        let versions = program.versions.count == 1 ? "1 version" : "\(program.versions.count) versions"
        guard program.status == .active, let calendar = program.calendar else { return versions }
        return "Week \(calendar.currentWeek()) of \(calendar.weeks) · \(versions)"
    }
}

/// One change on the timeline: avatar on the rail, what changed, who and
/// when, and the Current or Undone tag.
struct TimelineRow: View {
    let row: ProgramTimeline.Row
    let last: Bool
    let chevron: Bool

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            ReviewAvatar(row.who)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(alignment: .top) {
                    if !last {
                        Rectangle().fill(Palette.fillControlStrong).frame(width: 2)
                            .padding(.top, 40).padding(.bottom, -Space.s3)
                    }
                }
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: row.title)
                    .font(.topsetCallout.weight(.semibold))
                    .strikethrough(row.tag == .undone, color: Palette.ink3)
                    .foregroundStyle(row.tag == .undone ? Palette.ink3 : Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: row.meta).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                switch row.tag {
                case .current: Badge(verbatim: "Current", prominent: true).padding(.top, 3)
                case .undone: Badge(verbatim: "Undone").padding(.top, 3)
                case nil: EmptyView()
                }
            }
            Spacer(minLength: Space.s2)
            if chevron { Chevron().frame(maxHeight: .infinity) }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
