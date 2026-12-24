import DesignSystem
import SwiftUI
import Training

/// Kinds of cardio by group, or everything a search finds in one list. The
/// Cardio sheet starts the one tapped; Add past cardio logs it.
struct CardioKindList: View {
    let search: String
    let groups: [(group: CardioActivity.Group, kinds: [CardioActivity])]
    /// The one chosen now, which has a checkmark.
    var selected: CardioActivity?
    let onPick: (CardioActivity) -> Void

    /// Every kind, by group.
    static let every = CardioActivity.Group.allCases.map { group in
        (group: group, kinds: CardioActivity.allCases.filter { $0.group == group })
    }

    var body: some View {
        if search.isEmpty {
            ForEach(groups, id: \.group) { entry in
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(verbatim: entry.group.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        .padding(.horizontal, Space.s1)
                        .accessibilityAddTraits(.isHeader)
                    rows(entry.kinds)
                }
            }
        } else {
            let found = CardioActivity.matching(search)
            if found.isEmpty {
                SceneCard(
                    "outdoor-cycling", title: Text("Try another word"),
                    detail: Text("Search by class, machine or brand, such as spin, erg or Peloton."))
            } else {
                rows(found)
            }
        }
    }

    private func rows(_ kinds: [CardioActivity]) -> some View {
        VStack(spacing: 0) {
            ForEach(kinds) { kind in
                if kind != kinds.first { Divider().overlay(Palette.separator).padding(.leading, 66) }
                Button {
                    onPick(kind)
                } label: {
                    HStack(spacing: Space.s3) {
                        ExerciseIcon(kind.exerciseID, size: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: kind.title).font(.topsetBody).foregroundStyle(Palette.ink)
                            Text(verbatim: kind.line).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                        Spacer(minLength: Space.s2)
                        if kind == selected {
                            Image(systemName: "checkmark").font(.topsetHeadline).foregroundStyle(Palette.accentText)
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s2)
                    .frame(minHeight: 56)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(kind == selected ? .isSelected : [])
            }
        }
        .cardSurface()
    }
}
