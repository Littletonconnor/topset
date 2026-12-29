import SwiftUI

/// The weights a lifter picks up, at rest.
extension ComponentGallery {
    @MainActor static var gear: [Entry] {
        [
            Entry(id: "gym-weights", view: AnyView(gymWeights)),
            Entry(id: "weight-scenes", view: AnyView(weightScenes)),
            Entry(id: "plate-discs", view: AnyView(plateDiscs)),
        ]
    }

    @MainActor private static var gymWeights: some View {
        VStack(spacing: Space.s4) {
            HStack {
                GymWeight(.dumbbell, label: "55")
                GymWeight(.dumbbell, label: "102.5")
            }
            HStack {
                GymWeight(.kettlebell, label: "24")
                GymWeight(.stack, label: "50", share: 0.3)
                GymWeight(.stack, label: "142.5", share: 1)
            }
        }
        .frame(height: 300)
        .cardSurface()
    }

    @MainActor private static var plateDiscs: some View {
        VStack(alignment: .trailing, spacing: Space.s3) {
            PlateDiscs([45, 35, 25, 10, 5, 2.5].map { WeightPlate($0, metric: false) })
            PlateDiscs([45, 45, 45, 2.5].map { WeightPlate($0, metric: false) })
            PlateDiscs([25, 20, 15, 10, 5, 1.25].map { WeightPlate($0, metric: true) })
        }
        .padding(Space.s4)
        .cardSurface()
    }

    @MainActor private static var weightScenes: some View {
        VStack(spacing: Space.s3) {
            WeightScene("leg-press", light: .day) {
                LoadedPin(plates: [45, 45, 25].map { WeightPlate($0, metric: false) }, label: "115")
            }
            WeightScene("pull-up", light: .dusk) { LoadedPin(sets: ["10", "9", "8"]) }
            WeightScene("back-squat", light: .night) {
                WeightBar(plates: [45, 25].map { WeightPlate($0, metric: false) }, leading: 2)
                    .padding(.vertical, Space.s2)
            }
            WeightScene("medicine-ball-slam", light: .day) {
                GymWeight(.ball, label: "20").padding(.vertical, Space.s4)
            }
        }
        .frame(height: 630)
    }
}
