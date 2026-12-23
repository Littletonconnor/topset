import DesignSystem
import Store
import SwiftUI
import Training

/// Find my program, the first question: what the lifter wants most. A tap
/// answers it and moves on.
struct WantScreen: View {
    let onPick: (ReadyPrograms.Want) -> Void

    var body: some View {
        List {
            Section {
                ForEach(ReadyPrograms.Want.allCases) { want in
                    SceneChoice(want.title, detail: want.detail, exerciseID: want.drawing, isSelected: false) {
                        onPick(want)
                    }
                }
                .sceneChoiceRow()
            } header: {
                Text("What do you want most?").font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                    .textCase(nil)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, Space.s3)
                    .listRowInsets(EdgeInsets())
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension View {
    /// Room for a picture that taps in a list: no card behind it and no line under it.
    func sceneChoiceRow() -> some View {
        listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: Space.s3, trailing: 0))
    }
}

/// An answer's words: what it is over what it means.
struct AnswerText: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
