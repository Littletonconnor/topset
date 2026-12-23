import SwiftUI

/// How to do it, from a lift's ⋯ mid-workout or its own page: the lift's
/// drawing and muscles, then its cues. Opens at half height so the workout
/// stays in view. Explains only, so it has a close button and no Done.
public struct LiftGuideSheet: View {
    private let exerciseID: String
    private let name: String
    private let muscles: String
    private let helpers: String
    @Environment(\.dismiss) private var dismiss

    /// - Parameters:
    ///   - muscles: what the lift trains, "Chest".
    ///   - helpers: what else works, "Front delts, triceps"; empty when nothing does.
    public init(exerciseID: String, name: String, muscles: String, helpers: String) {
        self.exerciseID = exerciseID
        self.name = name
        self.muscles = muscles
        self.helpers = helpers
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    header
                    if let guide = LiftGuide.of(exerciseID) { LiftGuideView(guide) }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle("How to do it")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(exerciseID, size: 64)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name).font(.topsetTitle3).foregroundStyle(Palette.ink)
                Text(verbatim: muscles).font(.subheadline).foregroundStyle(Palette.ink2)
                if !helpers.isEmpty {
                    Text("Also \(helpers.lowercased())").font(.subheadline).foregroundStyle(Palette.ink2)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        LiftGuideSheet(
            exerciseID: "barbell-bench-press", name: "Barbell Bench Press", muscles: "Chest",
            helpers: "Front delts, triceps")
    }
}
