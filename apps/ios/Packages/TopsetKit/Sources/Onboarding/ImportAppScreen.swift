import DesignSystem
import HistoryFiles
import Store
import SwiftUI

/// One app's steps to its export, and a button that opens it. An export
/// already saved to Files is picked from here too.
struct ImportAppScreen: View {
    let app: ImportApp
    let onAdded: (HistoryImporter.Added) -> Void

    @Environment(\.openURL) private var openURL
    @State private var picking = false

    var body: some View {
        Form {
            Section {
                EmptyView()
            } header: {
                HStack(spacing: Space.s3) {
                    ImportSourceTile(app.source, size: 52)
                    Text(verbatim: app.source.title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                .textCase(nil)
                .listRowInsets(EdgeInsets())
                .padding(.vertical, Space.s2)
            }
            .listSectionSpacing(Space.s2)
            Section {
                ForEach(app.steps.indices, id: \.self) { index in
                    HStack(spacing: Space.s3) {
                        StepNumber(index + 1)
                        Text(app.steps[index]).font(.topsetBody).foregroundStyle(Palette.ink)
                        Spacer(minLength: 0)
                        if index == app.steps.count - 1 { StackMark(size: 36) }
                    }
                    .frame(minHeight: HitTarget.min)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text("Step \(index + 1). \(Text(app.steps[index]))"))
                }
            }
            Section {
                Button("Choose a saved export") { picking = true }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Open \(app.source.title)", action: open)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .modifier(ImportFile(isPicking: $picking, onAdded: onAdded))
    }

    /// The app itself when it answers to its link, else its App Store page.
    private func open() {
        guard let link = app.openURL, let store = app.storeURL else { return }
        openURL(link) { opened in
            if !opened { openURL(store) }
        }
    }
}

#Preview {
    NavigationStack { ImportAppScreen(app: ImportApp.all[0]) { _ in } }
}
