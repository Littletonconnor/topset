import Testing
import Training

@testable import Store

@Suite("Equipment list")
struct EquipmentListTests {
    private func found(_ query: String) -> [String] {
        EquipmentList.search(query).flatMap(\.items).map(\.id)
    }

    @Test("the list loads, each piece once")
    func loads() {
        #expect(EquipmentList.count > 100)
        #expect(Set(EquipmentList.items.map(\.id)).count == EquipmentList.count)
        #expect(EquipmentList.owned(in: ["bodyweight", "barbell"]) == 1)
    }

    @Test("search finds a piece by its name, another name or its group")
    func search() {
        #expect(found("hex bar") == ["trap_bar"])
        #expect(found("leg press") == ["leg_press_machine"])
        #expect(found("cardio").contains("rowing_machine"))
        #expect(found("flux capacitor").isEmpty)
        #expect(EquipmentList.search("") == EquipmentList.sections)
    }
}
