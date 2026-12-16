import DesignSystem
import Store
import SwiftUI
import Training

/// Build it for me, first: Your block, the same rows as Ask your AI, then Build it.
struct BlockFormScreen: View {
    @Binding var block: BlockChoices
    let experience: Experience
    let onBuild: () -> Void

    var body: some View {
        List {
            Section {
                EmptyView()
            } header: {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Build it for me").font(.topsetTitle1).foregroundStyle(Palette.ink).textCase(nil)
                    Text("Pick what this block is for. Topset builds it by the same rules, then you review it.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2).textCase(nil)
                }
                .listRowInsets(EdgeInsets())
            }
            BlockSection(block: $block, experience: experience)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("New program")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Build it", action: onBuild)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }
}
