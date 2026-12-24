import DesignSystem
import Store
import SwiftUI

/// "How to do it", which opens the cues for a lift or a machine. Nothing on
/// one the lifter made.
struct GuideRow: View {
    let exerciseID: String
    @State private var isOpen = false

    var body: some View {
        if LiftGuide.of(exerciseID) != nil {
            Button {
                isOpen = true
            } label: {
                HStack(spacing: Space.s3) {
                    Text("How to do it").font(.topsetBody).foregroundStyle(Palette.ink)
                    Spacer(minLength: 0)
                    Chevron()
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
                .cardSurface()
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $isOpen) {
                if let exercise = Catalog.exercise(exerciseID) {
                    LiftGuideSheet(
                        exerciseID: exercise.id, name: exercise.name, muscles: exercise.muscles,
                        helpers: exercise.helperMuscles)
                }
            }
        }
    }
}
