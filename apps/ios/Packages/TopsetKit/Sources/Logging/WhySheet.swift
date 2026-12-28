import DesignSystem
import Store
import SwiftUI
import Training

/// Why this weight, from the lift's ⋯ menu: a picture of where the weight is
/// going, today's step and its reason, then what moves it next. It opens as
/// tall as what it says. Explains only, so it has a close button and no Done.
struct WhySheet: View {
    let exerciseID: String
    let name: String
    let story: WhyThisWeight.Story
    let gym: GymInput

    /// The first guess at the height, before the words are measured.
    @State private var height: CGFloat = 480
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The bar with the title and the close button, over what scrolls.
    static let bar: CGFloat = 72

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    // The words say what it shows, and need its room at the largest text sizes.
                    if !typeSize.isAccessibilitySize { picture.clipShape(.rect(cornerRadius: Radius.xl)) }
                    words
                    if !story.rows.isEmpty { rows }
                    ForEach(story.notes, id: \.self) { note($0) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s4)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    height = $0
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Palette.bg)
            .navigationTitle("Why this weight")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.height(height + Self.bar), .large])
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private var picture: some View {
        switch story.picture {
        case .climb(let stacks, let ahead):
            PercentWeeks(name, weeks: stacks, ahead: ahead)
        case .lift(let loadLb):
            LoadedLift(exerciseID: exerciseID, loadLb: loadLb, gym: gym, isBest: false, done: [])
                .frame(height: 184)
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: story.title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if let line = story.line {
                Text(verbatim: line).font(.topsetBody).foregroundStyle(Palette.ink2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Space.s1)
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(story.rows, id: \.self) { row in
                if row != story.rows.first { Divider().padding(.leading, Space.s4) }
                SideBySide(alignment: .firstTextBaseline) {
                    Text(verbatim: row.label).font(.topsetBody).foregroundStyle(Palette.ink)
                } trailing: {
                    Text(verbatim: row.value).font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink2)
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    /// The state as a headline, today's line under it, then what it means.
    private func note(_ part: WhyThisWeight.Part) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: part.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if let line = part.reason ?? part.detail {
                Text(verbatim: line).font(.topsetBody).foregroundStyle(Palette.ink2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Space.s1)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    WhySheet(
        exerciseID: "barbell-bench-press", name: "Barbell Bench Press",
        story: .init(
            picture: .climb(
                [
                    .init(name: "Last time", weight: "190", load: 190), .init(name: "Today", weight: "195", load: 195),
                    .init(name: "Next", weight: "200", load: 200),
                ], ahead: [3]),
            title: "Same reps, more weight", line: "You got every rep last time.",
            rows: [.init(label: "Goes up at", value: "8, 8, 8")]),
        gym: .standard)
}
