import DesignSystem
import PhotosUI
import Store
import SwiftUI

/// You › Body › Progress photos: photos by month, newest first, added from the
/// photo library. They stay on this iPhone: never synced, never exported, and
/// never shown to an AI. Long-press a photo to share or delete it.
struct ProgressPhotosScreen: View {
    @State private var photos: [ProgressPhotos.Photo] = []
    @State private var picked: [PhotosPickerItem] = []
    @State private var deleting: ProgressPhotos.Photo?
    private let store = ProgressPhotos()
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 3)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                Label(
                    "Only on this iPhone. Photos never sync, never leave in an export, and no AI sees them.",
                    glyph: "lock"
                )
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                if photos.isEmpty {
                    ContentUnavailableView(
                        "Add your first photo", glyph: "photo",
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
                    Label("Add photos", glyph: "plus")
                }
            }
        }
        .onAppear { photos = store.all() }
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            Task { await add(items) }
        }
        .confirmationDialog(
            "Delete this photo?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible, presenting: deleting
        ) { photo in
            Button("Delete photo", role: .destructive) {
                store.delete(photo)
                photos = store.all()
            }
        }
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
                Button("Delete", glyph: "trash", role: .destructive) { deleting = photo }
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
        photos = store.all()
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
