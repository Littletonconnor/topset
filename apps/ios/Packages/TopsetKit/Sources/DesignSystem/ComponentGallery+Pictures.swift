import SwiftUI

/// The pictures: bars, the other weights and the lifter in the landscape.
extension ComponentGallery {
    @MainActor static var weightBars: some View {
        let loads: [WeightBar] = [
            WeightBar(plates: []),
            WeightBar(plates: [45, 45, 25, 10, 5, 2.5].map { WeightPlate($0, metric: false) }),
            WeightBar(plates: [35, 10].map { WeightPlate($0, metric: false) }),
            WeightBar(plates: [25, 20, 15, 10, 5, 2.5, 1.25].map { WeightPlate($0, metric: true) }, gold: true),
        ]
        return VStack(spacing: 0) {
            ForEach(loads.indices, id: \.self) { loads[$0].frame(height: 148) }
        }
        .cardSurface()
    }

    @MainActor static var gymWeights: some View {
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

    @MainActor static var liftScenes: some View {
        VStack(spacing: Space.s3) {
            LiftScene("pull-up", light: .day)
            LiftScene("push-up", light: .dusk)
            LiftScene("plank", light: .night, across: 0.7)
        }
        .frame(height: 470)
    }

    @MainActor static var weekLoadBars: some View {
        VStack(spacing: Space.s3) {
            WeekLoadBar(
                plates: [.init(color: .blue, name: "Squat"), .init(color: .blue, name: "Bench", gold: true)],
                planned: 4
            )
            .cardSurface()
            WeekLoadBar(plates: [.init(color: .blue, name: "Workout")], planned: nil).cardSurface()
        }
    }

    @MainActor static var blockClimbs: some View {
        VStack(spacing: Space.s3) {
            BlockClimb(weeks: 8, easy: [4, 8], current: 3, light: .day) {
                Circle().fill(Palette.plateBlue).frame(width: 34, height: 34)
            }
            BlockClimb(weeks: 12, easy: [6, 12], current: nil, light: .dusk) { EmptyView() }
            BlockClimb(weeks: 6, easy: [], current: 6, done: true, light: .night) { EmptyView() }
        }
        .frame(height: 700)
    }
}
