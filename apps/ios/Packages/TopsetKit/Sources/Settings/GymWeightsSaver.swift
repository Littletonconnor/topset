import Store
import SwiftData
import SwiftUI

extension View {
    /// Saves the gym's bar, plates and dumbbells as they change, and moves the weight steps with them.
    func savesWeights(of gym: Gym, for athlete: Athlete) -> some View {
        modifier(GymWeightsSaver(gym: gym, athlete: athlete))
    }
}

private struct GymWeightsSaver: ViewModifier {
    let gym: Gym
    let athlete: Athlete

    @Environment(\.modelContext) private var context
    /// The weight steps followed the gym as the page opened, so changing its plates or dumbbells moves them too.
    @State private var stepsFollow = false

    func body(content: Content) -> some View {
        content
            .onAppear { stepsFollow = Profile(context: context).stepsFollowGym(athlete) }
            .onChange(of: gym.barLb) { save() }
            .onChange(of: gym.platesLb) { save() }
            .onChange(of: gym.dumbbellMinLb) { save() }
            .onChange(of: gym.dumbbellMaxLb) { save() }
            .onChange(of: gym.dumbbellStepLb) { save() }
            .onDisappear {
                gym.dumbbellMinLb = min(max(1, gym.dumbbellMinLb), 250)
                gym.dumbbellMaxLb = min(max(gym.dumbbellMinLb, gym.dumbbellMaxLb), 250)
                save()
            }
    }

    private func save() {
        let profile = Profile(context: context)
        if stepsFollow { profile.useGymSteps(for: athlete) }
        profile.save()
    }
}
