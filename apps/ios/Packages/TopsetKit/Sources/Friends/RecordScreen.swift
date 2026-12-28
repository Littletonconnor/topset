import Contracts
import DesignSystem
import Store
import SwiftUI

/// One record: how far the lifter is from it, everyone ranked with the set or
/// the day it was done, and the way to go after it.
struct RecordScreen: View {
    let recordID: String
    let sync: SyncService
    /// Opens Cardio; nil where a run can't be started.
    var onRun: (() -> Void)?

    @State private var starting: RaceStart?

    var body: some View {
        LeadersReader { leaders in
            if let board = leaders.record(recordID) {
                page(board, me: leaders.me, light: TrailLight(at: .now)).safeAreaBar(edge: .bottom) { button(board) }
            }
        }
        .background(Palette.bg)
        .toolbar(.hidden, for: .tabBar)
        .sheet(item: $starting) { RaceStartSheet(start: $0, sync: sync) }
    }

    private func page(_ board: RecordBoard, me: Leaders.Person?, light: TrailLight) -> some View {
        LeaderPage(title: RecordText.name(board), light: light, backdrop: .lift(board.picture)) {
            LeaderHeadline(measure: RecordText.measure(board), title: RecordText.headline(board), light: light)
                .padding(.bottom, LeaderHeadline.overLifter)
        } rest: {
            VStack(spacing: 0) {
                ForEach(board.rows) { row in
                    if row.id != board.rows.first?.id { Divider().padding(.leading, LeaderRowInset.divider) }
                    line(row, board)
                }
                if board.mine == nil, let me {
                    Divider().padding(.leading, LeaderRowInset.divider)
                    LeaderRow(place: nil, person: me, detail: String(localized: "Not set yet")) {}
                        .accessibilityElement(children: .combine)
                }
                ForEach(board.hidden) { person in
                    Divider().padding(.leading, LeaderRowInset.divider)
                    LeaderRow(place: nil, person: person, detail: hidden(board)) {}
                        .accessibilityElement(children: .combine)
                }
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }

    private func line(_ row: RecordBoard.Row, _ board: RecordBoard) -> some View {
        LeaderRow(place: row.place, person: row.person, detail: RecordText.detail(row.entry, board.kind)) {
            HStack(spacing: Space.s3) {
                if board.kind == .lift {
                    FrontBar(plates: RecordRow.plates(row.entry.value)).frame(width: 90, height: 30)
                }
                Text(verbatim: RecordText.figure(row.entry.value, board.kind))
                    .font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                    .frame(minWidth: 62, alignment: .trailing)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func hidden(_ board: RecordBoard) -> String {
        board.isCardio
            ? String(localized: "Keeps workouts private") : String(localized: "Keeps lifts private")
    }

    @ViewBuilder
    private func button(_ board: RecordBoard) -> some View {
        if board.isCardio, let onRun {
            LeaderButton(title: String(localized: "Start a run"), systemImage: "play.fill", action: onRun)
        } else if let rival = board.rival, !rival.person.me {
            let name = rival.person.name
            let title =
                board.kind == .lift
                ? String(localized: "Challenge \(name) on \(RecordText.short(board))")
                : String(localized: "Challenge \(name)")
            LeaderButton(title: title, systemImage: "flag.checkered") {
                starting = RaceStart(
                    friendID: rival.id, kind: board.kind == .lift ? .lift : board.kind == .fastestMile ? .mile : nil,
                    exerciseID: board.exerciseID)
            }
        } else {
            LeaderButton(title: String(localized: "New challenge"), systemImage: "flag.checkered") {
                starting = RaceStart()
            }
        }
    }
}
