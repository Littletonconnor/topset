import SwiftUI

/// The pictures over a lift's page and its list of workouts.
extension ComponentGallery {
    @MainActor static var lifts: [Entry] {
        [
            Entry(id: "lift-pins", view: AnyView(liftPins)),
            Entry(id: "lift-racks", view: AnyView(liftRacks)),
        ]
    }

    /// A few workouts, a year of months with one touched, and years, at each hour.
    @MainActor static var liftPins: some View {
        VStack(spacing: Space.s3) {
            sky("smith-machine-squat", .night, pins([60, 85, 85, 85], ["Dec 7", "14", "23", "28"], note: "× 8"))
            sky(
                "barbell-bench-press", .day,
                pins(
                    [155, 160, 0, 170, 175, 175, 180, 190, 200, 205, 210, 215],
                    ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"], dots: 5), touched: 3)
            sky(
                "pull-up", .dusk,
                pins([6, 7, 7, 8, 8, 9], ["Jul", "Aug", "Sep", "Oct", "Nov", "Dec"], dots: 9))
        }
        .frame(width: 370)
    }

    /// One shelf of a month's workouts, and four of a year's.
    @MainActor static var liftRacks: some View {
        VStack(spacing: Space.s3) {
            HeaderPictureView(picture: .plateRack([shelf("December", 6)]), light: .night)
                .frame(height: 210).background(TrailLight.night.sky[0])
            HeaderPictureView(
                picture: .plateRack([
                    shelf("Jan to Mar", 14), shelf("Apr to Jun", 13), shelf("Jul to Sep", 9), shelf("Oct to Dec", 18),
                ]), light: .day
            )
            .frame(height: 210).background(TrailLight.day.sky[0])
        }
        .frame(width: 370)
    }

    private static func shelf(_ name: String, _ count: Int) -> KettlebellShelf {
        KettlebellShelf(
            id: name, name: name, bells: (0..<count).map { $0 % 5 == 2 }, detail: "Best 215", color: .blue,
            item: .plate,
            sizes: (0..<count).map { 0.8 + 0.2 * Double($0 + 1) / Double(count) })
    }

    private static func pins(
        _ loads: [Double], _ names: [String], note: String? = nil, dots: Int = 0
    ) -> [LoadPins.Pin] {
        let tallest = loads.max() ?? 0
        return loads.indices.map { place in
            LoadPins.Pin(
                id: place, value: loads[place], added: max(loads[place] - (loads[..<place].max() ?? .infinity), 0),
                tallest: tallest, plate: tallest > 20 ? 10 : 1, number: loads[place].formatted(),
                showsNumber: loads.count < 7 || place == 0 || place == loads.count - 1, name: names[place], note: note,
                dots: loads[place] > 0 ? dots : 0)
        }
    }

    @MainActor private static func sky(
        _ exerciseID: String, _ light: TrailLight, _ pins: [LoadPins.Pin], touched: Int? = nil
    ) -> some View {
        let room = LoadPins.room(beside: pins.count, width: 370)
        return VStack(spacing: Space.s2) {
            LoadPins(pins, light: light, touched: touched)
            LoadPins.Names(pins, light: light, width: 370, touched: touched)
        }
        .background {
            LiftSky(
                exerciseID, light: light, floor: LoadPins.height,
                plate: CGPoint(x: room.middle, y: LoadPins.height - room.figure * 0.52), lifter: room.middle,
                figure: room.figure, radius: 90)
        }
        .clipped()
    }
}
