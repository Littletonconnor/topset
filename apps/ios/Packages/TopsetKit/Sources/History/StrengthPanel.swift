import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The card under the rack: what is left to do for a level first, then how
/// much stronger everyone got, or the lifter's own numbers when no friend does the lift.
struct StrengthPanel: View {
    let lift: LiftStanding
    let colors: [String: PlateColor]
    /// Whether to offer adding a friend: only while the lifter has none.
    let offersFriends: Bool
    let onOpen: (StrengthSheet) -> Void
    let onRate: (OwnStrength.Unrated, Double) -> Void

    /// Friends in the card; the rest are behind See all.
    static let shown = 2

    var body: some View {
        switch lift.reading {
        case .rate(let set):
            Card { StrengthRatingKeys(set: set) { onRate(set, $0) } }
        case .details:
            Card {
                VStack(alignment: .leading, spacing: Space.s2) {
                    CardButton("Add your details") { onOpen(.details) }
                    ForEach(lift.friends.prefix(Self.shown), id: \.athleteID) { row($0) }
                }
            }
        case .level, .hardSet, .gains:
            if !lift.friends.isEmpty {
                Card { everyone }
            } else if hasNumbers || offersFriends {
                Card { alone }
            }
        }
    }

    private var everyone: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(Self.isAboutGains(lift.rows) ? "Stronger in 12 weeks" : "You and friends")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
            ForEach(Self.shortened(lift.rows), id: \.athleteID) { row($0) }
            if lift.friends.count > Self.shown {
                Button {
                    onOpen(.people(title: lift.name, rows: lift.rows))
                } label: {
                    HStack {
                        Text("See all \(lift.rows.count)").font(.topsetBody).foregroundStyle(.tint)
                        Spacer(minLength: 0)
                        Chevron()
                    }
                    .frame(minHeight: HitTarget.min)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func row(_ row: StrengthRowRecord) -> some View {
        StrengthRow(row: row, color: colors[row.athleteID])
    }

    private var hasNumbers: Bool { lift.own?.best != nil || lift.own?.bestE1RMLb != nil }

    private var alone: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            if hasNumbers {
                FigureRow {
                    if let best = lift.own?.best { StatFigure("Best set", value: best.display) }
                    if let max = lift.own?.bestE1RMLb {
                        StatFigure(
                            "Est. max", value: loadLabel(max, whole: true),
                            delta: StrengthText.gainInWeight(lift.own?.gain, lb: lift.own?.gainLb).map {
                                String(localized: "+\($0) in 12 weeks")
                            })
                    }
                }
            }
            if offersFriends {
                CardButton("Compare with a friend", .gray) { onOpen(.addFriends) }
            }
        }
    }

    static func isAboutGains(_ rows: [StrengthRowRecord]) -> Bool {
        rows.contains { StrengthText.gain($0.gainPct, lb: $0.gainLb) != nil }
    }

    /// The lifter and the first two friends; with more, one friend and See all.
    static func shortened(_ rows: [StrengthRowRecord]) -> [StrengthRowRecord] {
        let friends = rows.filter { !$0.me }
        return rows.filter(\.me) + friends.prefix(friends.count > shown ? 1 : shown)
    }
}

/// One person on a lift: face, name and how much stronger they got, else their level.
struct StrengthRow: View {
    let row: StrengthRowRecord
    let color: PlateColor?
    /// Their level under the name, where the rack isn't there to show it.
    var showsLevel = false

    static func name(_ row: StrengthRowRecord) -> String {
        row.me
            ? String(localized: "You")
            : (row.displayName.split(separator: " ").first.map(String.init) ?? row.displayName)
    }

    private var level: String? { row.level.flatMap(LiftLevel.Level.init(rawValue:)).map(StrengthText.levelName) }

    var body: some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: row.athleteID, name: row.displayName, me: row.me, size: 32, color: color)
            SideBySide {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: Self.name(row))
                        .font(row.me ? .topsetHeadline : .topsetBody)
                        .foregroundStyle(Palette.ink)
                        .maxLines(1)
                    if showsLevel, let level {
                        Text(verbatim: level).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            } trailing: {
                if let gain = StrengthText.gain(row.gainPct, lb: row.gainLb) {
                    Label(gain, systemImage: "arrow.up")
                        .labelStyle(.titleAndIcon)
                        .font(.topsetCallout.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(Palette.statusUp)
                        .accessibilityLabel(Text(StrengthText.spokenGain(row)))
                } else if !showsLevel, let level {
                    Text(verbatim: level).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
            }
        }
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
    }
}
