import DesignSystem
import Store
import SwiftUI

extension HomeScreen {
    /// The first part of Home, in whichever state today is.
    @ViewBuilder
    func todaySection(_ today: HomeToday) -> some View {
        switch today {
        case .noProgram:
            HomeSection("Your first program") {
                FirstProgramCard(
                    askTitle: connections.isEmpty ? "Connect your AI" : "Ask your AI for a program",
                    onAsk: { onRoute(connections.isEmpty ? .connectAI : .programs) },
                    onWrite: { onRoute(.programs) }
                )
            }
        case .startsLater(let day, let date):
            HomeSection("Up next") {
                UpNextCard(
                    eyebrow: "Starts \(date.formatted(.dateTime.weekday(.wide).day().month(.wide)))",
                    day: day, footer: UpNextCard.more(day)
                ) { onRoute(.programs) }
            }
        case .today(let day, let week):
            HomeSection("Up next") {
                UpNextCard(
                    eyebrow: "Week \(week) · \(now.formatted(.dateTime.weekday(.wide)))",
                    day: day, footer: UpNextCard.more(day)
                ) { onRoute(.programs) }
            }
        case .done(let name, let next):
            HomeSection("Done today") {
                DoneTodayCard(name: name, sets: setsToday, next: next) { onRoute(.programs) }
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
            HomeSection("Lifts", trailing: { Text("Tap one for its history") }) {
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

    /// Working sets logged today.
    var setsToday: Int {
        doneToday.reduce(0) { total, workout in
            total + workout.exercises.reduce(0) { $0 + $1.sets.count { $0.isLogged && $0.type == .working } }
        }
    }
}
