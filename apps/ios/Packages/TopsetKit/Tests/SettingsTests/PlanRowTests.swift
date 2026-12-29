import Contracts
import Foundation
import Store
import Testing

@testable import Settings

@MainActor
@Suite("Your plan")
struct PlanRowTests {
    @Test("the row says where the lifter stands")
    func headline() {
        let until = Date.now.addingTimeInterval(86_400)
        #expect(PlanText.headline(.init(state: .free)) == "Free for you")
        #expect(PlanText.headline(.init(state: .free, plan: .yearly, until: until)).hasPrefix("Free until "))
        #expect(PlanText.headline(.init(state: .paying, plan: .monthly, until: until)) == "Monthly")
        #expect(PlanText.headline(.init(state: .ended, plan: .yearly, until: until)) == "Subscribe to keep training")
    }

    @Test("prices read as what they buy")
    func prices() {
        #expect(PlanText.price(.init(plan: .yearly, price: "$24.99")) == "$24.99 a year")
        #expect(PlanText.price(.init(plan: .monthly, price: "$3.99")) == "$3.99 a month")
    }
}
