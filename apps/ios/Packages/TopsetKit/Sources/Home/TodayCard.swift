import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The workout Today is about: its words and its Start, which `TodaySky` draws at the top of the page, and here its lifts
/// with each one's starting weight, so the lifter sees the workout before starting it. Once today's is done, the next
/// workout takes its place, and what was lifted is in History. Topset owns it: the lifter never moves or removes it. While
/// its button is below what the lifter sees, and always at the accessibility text sizes, Home holds one at the foot of the
/// screen. Home leaves it out while a workout runs: the workout bar above the tabs resumes it.
struct TodayCard: View {
    let today: HomeToday
    /// What this week changed about the day, and why: "Lighter day · Claude: Zero sleep".
    var note: String?
    let week: (now: Int, of: Int)?
    /// The program is in the easy week after a long break.
    var isEasyWeek = false
    let hasAI: Bool
    /// The workout to come as it would open: this week's sets, each lift's load, and whether it is a deload.
    var opening: OpeningDay?
    /// The workout cut to the time the lifter picked, in place of the whole one.
    var short: ShortWorkout?
    /// Two sets of each lift or all of them, under Start after time away.
    var easy: EasySets?
    /// The set to beat, under its lift in the lineup.
    var beat: TodayLineup.Beat?
    let onRoute: (HomeRoute) -> Void
    /// Where the page's room ends, and what hears that Start is below it.
    var foot = CGFloat.infinity
    var onStartBelow: (Bool) -> Void = { _ in }
    @ScaledMetric(relativeTo: .body) private var drawing: CGFloat = 40

    /// There is something to list, or a way to the program.
    var hasBody: Bool { today.lineupDay != nil || showsProgramLink }

    var body: some View {
        if hasBody {
            TitledSection(today.lineupDay == nil ? "Program" : "Lifts") {
                VStack(alignment: .leading, spacing: 0) {
                    if let lineup {
                        TodayLineup(day: lineup, beat: beat, joined: opening?.joined ?? [:])
                        if let line = short?.leftOutLine {
                            Text(verbatim: line).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.leading, linkInset)
                                .padding(.trailing, Space.s4)
                                .padding(.bottom, Space.s3)
                        }
                    }
                    if showsProgramLink {
                        if lineup != nil { Divider().padding(.leading, linkInset) }
                        programLink
                    }
                }
                .padding(.vertical, Space.s1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardSurface()
            }
        }
    }

    /// The workout the card lists.
    var lineup: ProgramDay? { today.lineupDay.map { short?.day ?? opening?.day ?? $0 } }

    /// See program starts under the lifts' names, or at the card's edge with no lifts over it.
    private var linkInset: CGFloat { lineup == nil ? Space.s4 : TodayLineup.names(drawing) }

    private var programLink: some View {
        Button {
            onRoute(.programs)
        } label: {
            HStack(spacing: 3) {
                Text("See program")
                Spacer(minLength: 0)
                Chevron()
            }
            .padding(.leading, linkInset)
            .padding(.trailing, Space.s4)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .font(.topsetBody)
        .foregroundStyle(Palette.ink)
        .buttonStyle(.plain)
    }
}
