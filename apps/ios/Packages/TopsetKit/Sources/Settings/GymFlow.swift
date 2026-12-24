import Store
import SwiftData
import SwiftUI

/// The gym suggested weights snap to, in a sheet of its own: a new lifter's
/// way in from Today. `AppFeature` presents it; You › Units and equipment
/// pushes the same screen.
public struct GymFlow: View {
    private let athlete: Athlete
    private let onClose: () -> Void

    @Environment(\.modelContext) private var context
    @State private var gym: Gym?

    public init(athlete: Athlete, onClose: @escaping () -> Void) {
        self.athlete = athlete
        self.onClose = onClose
        _gym = State(initialValue: athlete.defaultGym)
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let gym { GymScreen(gym: gym, athlete: athlete) }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: onClose)
                }
            }
        }
        .onAppear {
            if gym == nil { gym = Profile(context: context).defaultGym(of: athlete) }
        }
    }
}
