import DesignSystem
import SwiftUI
import Training

/// The second question, for a lifter whose days Topset doesn't know: how many a week.
struct HowManyDaysScreen: View {
    /// The first answer, whose lift stands beside the question.
    let want: ReadyPrograms.Want
    let onPick: (Int) -> Void

    var body: some View {
        List {
            SceneSection(
                SceneCard(
                    want.drawing, title: Text("How many days a week can you train?"),
                    detail: Text("Pick what you can keep up. You can change your days any week.")))
            Section {
                ForEach(2...6, id: \.self) { count in
                    Button {
                        onPick(count)
                    } label: {
                        HStack(spacing: Space.s3) {
                            Text("\(count) days").font(.topsetHeadline).foregroundStyle(Palette.ink)
                            Spacer(minLength: 0)
                            Chevron()
                        }
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Palette.surface1)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
    }
}
