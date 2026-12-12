import DesignSystem
import Foundation
import Store
import SwiftUI

extension HomeScreen {
    /// "ChatGPT" when one app is connected; "your AI" with several.
    static func askName(_ connections: [AIConnection]) -> String {
        let clients = Set(connections.filter(\.isActive).map(\.client))
        return clients.count == 1 ? clients.first?.name ?? "" : String(localized: "your AI")
    }

    /// The first part of Home, in whichever state today is.
    @ViewBuilder
    func todaySection(_ today: HomeToday) -> some View {
        switch today {
        case .noProgram:
            HomeSection("Your first program") {
                FirstProgramCard(
                    askTitle: connections.isEmpty
                        ? "Connect your AI" : "Ask \(Self.askName(connections)) for a program",
                    onAsk: { onRoute(connections.isEmpty ? .connectAI : .programs) },
                    onWrite: { onRoute(.programs) }
                )
            }
        case .ended(let name):
            HomeSection("Program finished") {
                FirstProgramCard(
                    intro:
                        "\(name) is done. Ask your AI for the next block from what you logged, or write it yourself.",
                    askTitle: connections.isEmpty
                        ? "Connect your AI" : "Ask \(Self.askName(connections)) for the next block",
                    onAsk: { onRoute(connections.isEmpty ? .connectAI : .programs) },
                    onWrite: { onRoute(.programs) }
                )
            }
        case .startsLater(let day, let date):
            HomeSection("Up next") {
                UpNextCard(
                    eyebrow: Text("Starts \(date, format: .dateTime.weekday(.wide).day().month(.wide))"),
                    day: day, footer: UpNextCard.more(day)
                ) { onRoute(.programs) }
            }
        case .today(let day, let week):
            HomeSection("Up next") {
                UpNextCard(
                    eyebrow: Text(verbatim: "Week \(week) · \(snapshot.weekday)"),
                    day: day, footer: UpNextCard.more(day)
                ) { onRoute(.programs) }
            }
        case .done(let name, let next):
            HomeSection("Done today") {
                DoneTodayCard(name: name, sets: snapshot.setsToday, next: next) { onRoute(.programs) }
            }
        case .rest(let next):
            HomeSection("Rest day") {
                RestDayCard(next: next) { onRoute(.programs) }
            }
        }
    }

    /// The main lifts' estimated max, or what will show here after the first workout.
    @ViewBuilder
    var liftsSection: some View {
        if lifts.isEmpty {
            HomeSection("Lifts") {
                HStack(spacing: Space.s3) {
                    RowIcon("chart.xyaxis.line")
                    Text("Your lifts show up here after the first workout, each with an estimated max.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s4)
                .homeCard()
            }
        } else {
            HomeSection("Lifts", note: Text("Tap one for its history")) {
                VStack(spacing: 0) {
                    ForEach(lifts) { stats in
                        Button {
                            onRoute(.exercise(id: stats.exerciseID))
                        } label: {
                            LiftRow(stats: stats, now: now).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        if stats.exerciseID != lifts.last?.exerciseID {
                            Divider().padding(.leading, Space.s4 + 40 + Space.s3)
                        }
                    }
                }
                .homeCard()
            }
        }
    }
}
