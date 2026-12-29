import Contracts
import DesignSystem
import Store
import StoreKit
import SwiftData
import SwiftUI

/// You › Your plan: what the lifter has, what it costs and when it renews.
/// Changing or cancelling is Apple's own sheet.
struct PlanScreen: View {
    let athlete: Athlete
    @Environment(MembershipService.self) private var membership: MembershipService?
    @Query(WorkoutQuery.completed()) private var workouts: [Workout]
    @State private var managing = false

    var body: some View {
        let standing = membership?.standing ?? MembershipRecord(state: .none)
        Form {
            SceneSection(
                SceneCard(
                    Self.lift(standing), title: Text(verbatim: PlanText.headline(standing)), detail: detail(standing)))
            rows(standing, price: membership?.price(of: standing.plan))
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Your plan")
        .navigationBarTitleDisplayMode(.inline)
        .manageSubscriptionsSheet(isPresented: $managing)
        .onChange(of: managing) { _, open in
            if !open { Task { await membership?.refresh() } }
        }
    }

    @ViewBuilder
    private func rows(_ standing: MembershipRecord, price: PlanPrice?) -> some View {
        if standing.state == .free, standing.until == nil {
            Section {
                LabeledContent("Price", value: String(localized: "Free"))
            } footer: {
                Text("Everything in Topset is yours to use.")
            }
        } else if standing.state == .paymentFailed {
            Section {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Payment didn’t go through").font(.topsetHeadline)
                    if let until = standing.until {
                        Text("Update your card by \(PlanText.day(until)) to keep training.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                Button("Update payment") { managing = true }
            }
        } else {
            Section {
                if let price, standing.renews || standing.state == .paying {
                    LabeledContent(
                        standing.state == .free ? "Then" : "Price", value: PlanText.price(price))
                }
                if standing.state == .paying || !standing.renews, let until = standing.until {
                    LabeledContent(
                        standing.renews ? "Renews" : "Ends",
                        value: PlanText.longDay(until))
                }
                if standing.plan != nil { Button("Change or cancel") { managing = true } }
            } footer: {
                if standing.plan != nil { Text("Changes open in the App Store.") }
            }
        }
    }

    private func detail(_ standing: MembershipRecord) -> Text? {
        if standing.state == .free, standing.until == nil { return Text("With no end date") }
        guard let first = workouts.map(\.startedAt).min() else { return nil }
        if standing.state == .free { return Text("^[\(workouts.count) workout](inflect: true) so far") }
        return Text("^[\(workouts.count) workout](inflect: true) since \(first, format: .dateTime.month(.wide))")
    }

    static func lift(_ standing: MembershipRecord) -> String {
        switch standing.state {
        case .free: standing.until == nil ? "kettlebell-swing" : "farmers-carry"
        default: "deadlift"
        }
    }
}
