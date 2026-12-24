import DesignSystem
import SwiftUI
import Training

/// Every kind of cardio with a search, to log a past one as.
struct CardioKindPicker: View {
    let selected: CardioActivity
    let onPick: (CardioActivity) -> Void
    @State private var search = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                CardioKindList(search: search, groups: CardioKindList.every, selected: selected, onPick: onPick)
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s6)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Palette.bg)
        .navigationTitle("Kind")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Search cardio")
    }
}
