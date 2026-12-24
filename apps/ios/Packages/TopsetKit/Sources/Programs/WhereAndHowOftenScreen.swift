import DesignSystem
import Store
import SwiftUI
import Training

/// The second question, for a lifter whose days Topset doesn't know: where
/// they train and how many days a week. Setup doesn't ask either, so the
/// program they get fits the room they are in.
struct WhereAndHowOftenScreen: View {
    /// The first answer, whose lift stands beside the question.
    let want: ReadyPrograms.Want
    let onPick: (Int, TrainingPlace) -> Void

    @State private var place: TrainingPlace

    init(want: ReadyPrograms.Want, place: TrainingPlace, onPick: @escaping (Int, TrainingPlace) -> Void) {
        self.want = want
        self.onPick = onPick
        _place = State(initialValue: place)
    }

    var body: some View {
        List {
            SceneSection(
                SceneCard(
                    want.drawing, title: Text("Where, and how many days?"),
                    detail: Text("Pick what you can keep up. You can change both any time.")))
            Section(label: "Where do you train?") {
                Picker("Where do you train?", selection: $place) {
                    ForEach(TrainingPlace.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section(label: "How many days a week?") {
                ForEach(2...6, id: \.self) { count in
                    Button {
                        onPick(count, place)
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
        .cue(.selection, trigger: place)
    }
}
