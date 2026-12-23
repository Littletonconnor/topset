import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// You as a friend sees you, over the switches: turn one off and that part
/// leaves the card. It shows your newest workout, and an example before
/// there is one.
struct SharingPreview: View {
    let tab: FriendsTabRecord
    let sharing: FriendSharingRecord
    let showsPhoto: Bool
    let name: String
    /// Your days this week, as the phone knows them.
    let days: Int

    private var me: FriendRecord? { tab.people.first(where: \.me) }

    var body: some View {
        let lift = Self.lift(tab)
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(spacing: Space.s3) {
                // Someone who hides their photo is an initial to friends, even while you see it elsewhere.
                FriendFace(id: "me", name: name, me: showsPhoto, size: 48, color: .blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: Self.line(sharing, lift: lift, unit: .current))
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
            }
            .accessibilityElement(children: .combine)
            if sharing.days {
                let planned = max(me?.week?.planned ?? 3, days)
                WeekLoadBar(
                    plates: (0..<days).map { _ in LoadedBar.Plate(color: .blue, name: FriendsText.firstName(name)) },
                    planned: planned
                )
                .motionTransition(.fade)
            }
            if sharing.workouts {
                LiftScene(lift.exerciseID, light: TrailLight(at: .now), across: 0.7)
                    .frame(height: 120)
                    .clipShape(.rect(cornerRadius: Radius.md))
                    .motionTransition(.fade)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .motion(.layout, value: sharing)
    }

    /// The best lift of the lifter's newest workout, else a bench press to stand for it.
    static func lift(_ tab: FriendsTabRecord) -> FriendLiftRecord {
        let newest = tab.mine?.first { !$0.lifts.isEmpty }
        return newest?.lifts.first(where: \.newBest) ?? newest?.lifts.first
            ?? FriendLiftRecord(
                exerciseID: "barbell-bench-press", topSet: .init(loadLb: 135, reps: 8, rpe: 8), newBest: false)
    }

    /// "Bench Press 135 lb × 8", with the weight only while friends see it.
    static func line(_ sharing: FriendSharingRecord, lift: FriendLiftRecord, unit: WeightUnit) -> String {
        guard sharing.workouts else {
            return sharing.days || sharing.strength
                ? String(localized: "Workouts kept private") : String(localized: "Friends see only your name")
        }
        var shown = lift
        if !sharing.weights { shown.topSet = nil }
        return FriendNews.best(shown, unit: unit)
    }
}
