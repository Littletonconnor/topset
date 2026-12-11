import Foundation
import Testing

@testable import Activities

@Suite("Widget snapshot store")
struct WidgetSnapshotStoreTests {
    let url = FileManager.default.temporaryDirectory.appending(path: "snapshot-\(UUID().uuidString).json")

    private var snapshot: WidgetSnapshot {
        let lift = WidgetSnapshot.Lift(
            id: "barbell-bench-press", name: "Bench Press", shortName: "Bench", e1rmLb: 247, changeLb: 12,
            history: [235, 247])
        return WidgetSnapshot(
            writtenAt: Date(timeIntervalSince1970: 1_796_000_000), next: nil,
            week: .init(
                done: 2, target: 4, tonnageLb: 28_400, trained: [true, false, true, false, false, false, false]),
            lifts: [lift], workoutRunning: false)
    }

    @Test("reads back what it wrote")
    func roundTrip() {
        WidgetSnapshotStore.write(snapshot, to: url, reload: false)
        #expect(WidgetSnapshotStore.read(from: url) == snapshot)
    }

    @Test("reads the empty snapshot when there is no file")
    func missing() {
        #expect(WidgetSnapshotStore.read(from: url) == .empty)
        #expect(WidgetSnapshotStore.read(from: nil) == .empty)
    }
}
