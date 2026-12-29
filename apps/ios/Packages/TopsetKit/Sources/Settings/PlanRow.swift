import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Your plan in You, once payment is on for the lifter.
struct PlanRow: View {
    @Environment(MembershipService.self) private var membership: MembershipService?

    var body: some View {
        if let membership, membership.isAsked {
            NavigationLink(value: SettingsPage.plan) {
                SettingsLabel("Your plan", verbatimDetail: PlanText.headline(membership.standing), symbol: "creditcard")
            }
        }
    }
}

/// The words for where a lifter stands.
enum PlanText {
    /// "Free until January 4", "Yearly", "Free for you".
    static func headline(_ standing: MembershipRecord) -> String {
        switch standing.state {
        case .free:
            guard let until = standing.until else { return String(localized: "Free for you") }
            return String(localized: "Free until \(day(until))")
        case .paying, .paymentFailed: return name(standing.plan)
        case .none, .ended: return String(localized: "Subscribe to keep training")
        }
    }

    static func name(_ plan: MembershipRecord.Plan?) -> String {
        plan == .monthly ? String(localized: "Monthly") : String(localized: "Yearly")
    }

    /// "$24.99 a year"
    static func price(_ price: PlanPrice) -> String {
        price.plan == .yearly
            ? String(localized: "\(price.price) a year") : String(localized: "\(price.price) a month")
    }

    /// "January 4"
    static func day(_ date: Date) -> String { date.formatted(.dateTime.month(.wide).day()) }

    /// "January 4, 2028"
    static func longDay(_ date: Date) -> String { date.formatted(.dateTime.month(.wide).day().year()) }
}
