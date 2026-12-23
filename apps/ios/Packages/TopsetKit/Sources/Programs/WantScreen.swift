import DesignSystem
import Store
import SwiftUI
import Training

/// Find my program, the first question: what the lifter wants most. A tap
/// answers it and moves on.
struct WantScreen: View {
    let onPick: (ReadyPrograms.Want) -> Void

    var body: some View {
        QuestionList(title: Text("What do you want most?"), detail: nil) {
            ForEach(ReadyPrograms.Want.allCases) { want in
                Button {
                    onPick(want)
                } label: {
                    HStack(spacing: Space.s3) {
                        ExerciseIcon(want.drawing, size: 44)
                        AnswerText(title: want.title, detail: want.detail)
                        Spacer(minLength: 0)
                        Chevron()
                    }
                    .padding(.vertical, Space.s2)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .listRowBackground(Palette.surface1)
            }
        }
    }
}

/// The second question, for a lifter whose days Topset doesn't know: how many a week.
struct HowManyDaysScreen: View {
    let onPick: (Int) -> Void

    var body: some View {
        QuestionList(
            title: Text("How many days a week can you train?"),
            detail: Text("Pick what you can keep up. You can change your days any week.")
        ) {
            ForEach(2...6, id: \.self) { count in
                Button {
                    onPick(count)
                } label: {
                    HStack(spacing: Space.s3) {
                        Text(verbatim: String(localized: "\(count) days")).font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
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
}

/// A question as a page: its title, a line under it, and one group of answers.
private struct QuestionList<Answers: View>: View {
    let title: Text
    let detail: Text?
    @ViewBuilder let answers: Answers

    var body: some View {
        List {
            Section {
                answers
            } header: {
                VStack(alignment: .leading, spacing: Space.s2) {
                    title.font(.topsetLargeTitle).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                    if let detail { detail.font(.topsetCallout).foregroundStyle(Palette.ink2) }
                }
                .textCase(nil)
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
