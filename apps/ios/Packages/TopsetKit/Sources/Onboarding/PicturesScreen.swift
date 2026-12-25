import DesignSystem
import HistoryFiles
import PhotosUI
import Store
import SwiftData
import SwiftUI

/// Workouts from an app with no export: pictures of the last week or two,
/// read on the phone, then checked. A spreadsheet is a tap away.
struct PicturesScreen: View {
    let onAdded: (HistoryImporter.Added) -> Void

    /// Two weeks of daily workouts, two screens each, with room over.
    static let most = 30

    @Environment(\.modelContext) private var context
    @State private var picking = false
    @State private var picked: [PhotosPickerItem] = []
    @State private var log: PictureLog?
    @State private var stopped: HistoryImporter.Arrival?

    var body: some View {
        Form {
            SetupTitle(
                title: Text("Screenshot your last workouts"),
                subtitle: Text("A photo of a notebook works too."), scene: "front-rack-carry")
            Section {
                step(1, "Open a workout in your old app")
                step(2, "Take a screenshot")
                step(3, "Do it for the last week or two")
            }
            Section {
                NavigationLink {
                    ImportFileScreen(onAdded: onAdded)
                } label: {
                    Text("Choose a file instead").foregroundStyle(Palette.ink)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Choose screenshots") { picking = true }
                .working(!picked.isEmpty)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .photosPicker(
            isPresented: $picking, selection: $picked, maxSelectionCount: Self.most, selectionBehavior: .ordered,
            matching: .images
        )
        .task(id: picked) { await read() }
        .navigationDestination(item: $log) { PicturesCheckScreen($0, onAdded: onAdded) }
        .navigationDestination(item: $stopped) { arrival in
            ImportStoppedScreen(arrival) { stopped = nil }
        }
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: Space.s3) {
            StepNumber(number)
            Text(text).font(.topsetBody).foregroundStyle(Palette.ink)
        }
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Step \(number). \(Text(text))"))
    }

    private func read() async {
        guard !picked.isEmpty else { return }
        var pages: [[PictureText]] = []
        for item in picked {
            // A picture gone from the library or still in iCloud with no signal is part of normal use.
            guard let data = try? await item.loadTransferable(type: Data.self) else { continue }
            pages.append(await PictureScanner.text(in: data))
        }
        guard !Task.isCancelled else { return }
        let found = await HistoryImporter(context: context).read(pages)
        // The same pictures can be chosen again after going back.
        picked = []
        if found.workouts.isEmpty { stopped = .noSetsInPictures } else { log = found }
    }
}

#Preview {
    NavigationStack { PicturesScreen { _ in } }
}
