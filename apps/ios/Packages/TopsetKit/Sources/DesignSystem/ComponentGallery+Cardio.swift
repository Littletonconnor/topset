import SwiftUI

extension ComponentGallery {
    @MainActor static var cardio: [Entry] {
        [
            Entry(id: "mile-flags", view: AnyView(mileFlags)),
            Entry(id: "cardio-racks", view: AnyView(cardioRacks)),
            Entry(id: "day-racks", view: AnyView(dayRacks)),
            Entry(id: "day-rack-weeks", view: AnyView(weekRack)),
            Entry(id: "gain-racks", view: AnyView(gainRacks)),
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

    /// Who trained on which day, and a month of walks that starts on a Tuesday.
    @MainActor static var dayRacks: some View {
        VStack(spacing: 0) {
            DayRackView(
                rack: DayRack(
                    days: ["Wed", "Thu", "Fri", "Sat", "Sun", "Mon", "Today"],
                    shelves: [
                        person("Sam", .blue, [1, 2, 5, 6], isMe: true), person("Maya", .white, [0, 4]),
                        person("Alexandra", .red, []),
                    ], now: .column(6)), light: .day, opens: .tap { _ in })
            DayRackView(
                rack: DayRack(
                    days: ["M", "T", "W", "T", "F", "S", "S"],
                    shelves: (0..<5).map { week in
                        .init(
                            id: "\(week)",
                            front: .dates(
                                (0..<7).map { week * 7 + $0 }.map { (1...31).contains($0) ? $0 : nil }),
                            trained: [4 - week], color: .blue, spoken: "")
                    }, item: .boot, now: .date(24)), light: .day)
        }
        .background(TrailLight.day.sky[0])
    }

    /// Four weeks across two months, with today on the last.
    @MainActor static var weekRack: some View {
        DayRackView(
            rack: DayRack(
                days: ["M", "T", "W", "T", "F", "S", "S"],
                shelves: (0..<4).map { week in
                    .init(
                        id: "\(week)",
                        front: .dates(
                            (0..<7).map { (week * 7 + $0 + 29) % 30 + 1 },
                            names: week == 0 ? [0: "Nov 30", 1: "Dec 1"] : [:]),
                        trained: week == 3 ? [0, 1, 3] : [0, 1, 3, 4 + week], color: .green, spoken: "")
                }, now: .date(24)), light: .day
        )
        .background(TrailLight.day.sky[0])
    }

    /// Lifts that went up, on one shelf and on two, and where they are before any has.
    @MainActor static var gainRacks: some View {
        VStack(spacing: 0) {
            GainRackView(rack: GainRack(plates(3, isGain: false), isTall: false), light: .day)
            GainRackView(rack: GainRack(plates(7, isGain: true), isTall: false), light: .day)
        }
        .background(TrailLight.day.sky[0])
    }

    private static func plates(_ count: Int, isGain: Bool) -> [GainRack.Plate] {
        [
            "Back Squat", "Close-Grip Bench Press", "Deadlift", "Dumbbell Shoulder Press", "Pull-Up", "Leg Press",
            "Cable Row",
        ].prefix(count).enumerated().map { index, name in
            .init(
                id: name, name: name, figure: isGain ? "+\(Double(index + 1) * 2.5)" : "\(135 + index * 45)",
                unit: "reps", isGain: isGain, spoken: name)
        }
    }

    private static func person(
        _ name: String, _ color: PlateColor, _ trained: Set<Int>, isMe: Bool = false
    ) -> DayRack.Shelf {
        .init(
            id: name, front: .person(name: name, owner: .init(id: name, isMe: isMe)), trained: trained, color: color,
            spoken: "Trained \(trained.count) of the last 7 days")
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
