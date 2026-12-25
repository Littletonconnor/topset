import DesignSystem
import HistoryFiles
import Store
import SwiftUI

/// Bring your old workouts in, as a sheet from Today, History and You › Your
/// data: tap the app you use now, then its steps. The export comes back
/// through the share sheet, or as a file picked here. Any other app comes in
/// from screenshots.
public struct ImportHistoryFlow: View {
    private let onAdded: (HistoryImporter.Added) -> Void

    @Environment(\.dismiss) private var dismiss

    /// `onAdded` closes the sheet and shows the workouts in History.
    public init(onAdded: @escaping (HistoryImporter.Added) -> Void) {
        self.onAdded = onAdded
    }

    public var body: some View {
        NavigationStack {
            Form {
                SetupTitle(
                    title: Text("Which app do you use now?"),
                    subtitle: Text("Your bests and next weights start where you left off."), scene: "trap-bar-deadlift")
                apps
                another
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .navigationDestination(for: HistoryFile.Source.self) { source in
                if let app = ImportApp.all.first(where: { $0.source == source }) {
                    ImportAppScreen(app: app, onAdded: onAdded)
                } else {
                    PicturesScreen(onAdded: onAdded)
                }
            }
        }
    }

    private var apps: some View {
        Section {
            ForEach(ImportApp.all) { app in
                NavigationLink(value: app.source) {
                    HStack(spacing: Space.s3) {
                        ImportSourceTile(app.source)
                        Text(verbatim: app.source.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var another: some View {
        Section {
            NavigationLink(value: HistoryFile.Source.pictures) {
                HStack(spacing: Space.s3) {
                    RowIcon("photo.on.rectangle").frame(width: ImportSourceTile.side)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Another app").font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text("From screenshots or a file").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}

#Preview {
    ImportHistoryFlow { _ in }
}
