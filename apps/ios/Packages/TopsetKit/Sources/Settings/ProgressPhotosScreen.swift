import DesignSystem
import PhotosUI
import Store
import SwiftUI

/// You › Body › Progress photos: photos by month, newest first, added from the
/// photo library. They stay on this iPhone: never synced, never exported, and
/// never shown to an AI. Touch and hold a photo to share or delete it; a
/// delete waits for its Undo to go before the file goes.
struct ProgressPhotosScreen: View {
    @State private var photos: [ProgressPhotos.Photo] = []
    @State private var picked: [PhotosPickerItem] = []
    /// Deleted, kept on disk until its Undo goes.
    @State private var pending: ProgressPhotos.Photo?
    @State private var toast: ToastMessage?
    private let store = ProgressPhotos()
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 3)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                SceneCard(
                    "dumbbell-curl",
                    title: photos.isEmpty ? Text("See the change") : Text("^[\(photos.count) photo](inflect: true)"),
                    detail: Text(
                        "Only on this iPhone. Photos never sync, never leave in an export, and no AI sees them."))
                if photos.isEmpty {
                    ContentUnavailableView(
                        "Add your first photo", systemImage: "photo",
                        description: Text("Same spot, same light, every few weeks shows the change best."))
                }
                ForEach(Self.months(photos), id: \.month) { group in
                    Text(verbatim: Self.title(group.month)).font(.topsetTitle3).foregroundStyle(Palette.ink)
                    LazyVGrid(columns: columns, spacing: 3) {
                        ForEach(group.photos) { photo in tile(photo) }
                    }
                    .clipShape(.rect(cornerRadius: Radius.sm))
                }
            }
            .padding(Space.s4)
        }
        .background(Palette.bg)
        .navigationTitle("Progress photos")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                PhotosPicker(selection: $picked, matching: .images) {
                    Label("Add photos", systemImage: "plus")
                }
            }
        }
        .onAppear { reload() }
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            Task { await add(items) }
        }
        .toast($toast) { commitDelete() }
        .onDisappear { commitDelete() }
    }

    private func reload() {
        photos = store.all().filter { $0.id != pending?.id }
    }

    /// Off the grid at once, with Undo; the file goes when the toast does.
    private func delete(_ photo: ProgressPhotos.Photo) {
        commitDelete()
        pending = photo
        Motion.animate(.layout) { reload() }
        toast = .undo(String(localized: "Photo deleted")) {
            pending = nil
            Motion.animate(.layout) { reload() }
        }
    }

    private func commitDelete() {
        guard let photo = pending else { return }
        pending = nil
        store.delete(photo)
    }

    private func tile(_ photo: ProgressPhotos.Photo) -> some View {
        Color.clear
            .aspectRatio(3 / 4, contentMode: .fit)
            .overlay {
                AsyncImage(url: photo.url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Palette.surface2
                }
            }
            .clipped()
            .contextMenu {
                ShareLink(item: photo.url)
                Button("Delete", systemImage: "trash", role: .destructive) { delete(photo) }
            }
            .accessibilityLabel(Text(verbatim: "Progress photo, \(photo.localDate)"))
    }

    /// Saves each picked photo under the day it was taken, or today.
    private func add(_ items: [PhotosPickerItem]) async {
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self) else { continue }
            store.add(data, takenOn: LocalDate.string(for: .now))
        }
        picked = []
        reload()
    }

    struct Month {
        var month: String
        var photos: [ProgressPhotos.Photo]
    }

    static func months(_ photos: [ProgressPhotos.Photo]) -> [Month] {
        Dictionary(grouping: photos, by: \.month).keys.sorted(by: >).map { month in
            Month(month: month, photos: photos.filter { $0.month == month })
        }
    }

    /// "2026-12" → "December 2026".
    static func title(_ month: String) -> String {
        let parts = month.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2,
            let date = Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: 1))
        else { return month }
        return date.formatted(.dateTime.month(.wide).year())
    }
}
