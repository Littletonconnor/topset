import SwiftUI

extension ComponentGallery {
    @MainActor static var cardio: [Entry] {
        [
            Entry(id: "mile-flags", view: AnyView(mileFlags)),
            Entry(id: "cardio-racks", view: AnyView(cardioRacks)),
            Entry(id: "start-tiles", view: AnyView(starts)),
            // The words push the picture down.
            Entry(id: "start-tiles-largest-text", view: AnyView(starts.dynamicTypeSize(.accessibility5))),
            Entry(id: "cardio-scenes", view: AnyView(cardioScenes)),
            Entry(id: "cardio-cards", view: AnyView(cardioCards)),
        ]
    }

    /// A run's flags at each hour, the fastest gold and one with no room for its time.
    @MainActor static var mileFlags: some View {
        VStack(spacing: Space.s3) {
            ForEach(TrailLight.allCases, id: \.self) { light in
                LiftSky(
                    "outdoor-run", light: light, floor: 170, plate: CGPoint(x: 286, y: 92), lifter: 296, figure: 120
                )
                .overlay(alignment: .topLeading) {
                    HStack(spacing: Space.s1) {
                        MileFlag(height: 74, time: "9:28", isFastest: false, light: light)
                        MileFlag(height: 96, time: "9:20", isFastest: false, light: light)
                        MileFlag(height: 146, time: "9:05", isFastest: true, light: light)
                        MileFlag(height: 110, time: nil, isFastest: false, light: light)
                    }
                    .frame(width: 184, height: 170)
                    .padding(.leading, Space.s4)
                }
                .frame(height: 200)
                .clipped()
            }
        }
    }

    /// Everything that can stand on a rack for cardio, one of each gold.
    @MainActor static var cardioRacks: some View {
        KettlebellRack(
            [
                shelf("Runs", .shoe, "5 h 10 min"), shelf("Rides", .wheel, "4 h 5 min"),
                shelf("Walks", .boot, "1 h 45 min"), shelf("Swims", .goggles, "40 min"),
                shelf("Rows", .stopwatch, "9 min"),
            ], light: .day, opens: .tap { _ in }
        )
        .background(TrailLight.day.sky[0])
    }

    /// Two tiles that start something, one never done before, and the way to a goal, part of it and met.
    @MainActor static var starts: some View {
        VStack(spacing: Space.s3) {
            HStack(spacing: Space.s3) {
                StartTile("Outdoor run", detail: "4 mi, Monday", exerciseID: "outdoor-run") {}
                StartTile("Treadmill walk", detail: nil, exerciseID: "treadmill-walk") {}
            }
            .fixedSize(horizontal: false, vertical: true)
            GoalRun("outdoor-run", share: 0.4, light: .day).frame(height: 190)
            GoalRun("outdoor-run", share: 1, light: .dusk).frame(height: 190)
        }
        .environment(
            \.skyTime,
            Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_797_206_400)).addingTimeInterval(43_200))
    }

    private static func shelf(_ name: String, _ item: RackItem, _ detail: String) -> KettlebellShelf {
        KettlebellShelf(
            id: name, name: name, bells: [false, false, true, false], detail: detail, color: .blue, item: item)
    }
}
