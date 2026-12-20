import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Share a moment: the card as it will look, its size and colour, and Show
/// weights; then the system share sheet. With an account the share carries
/// the lifter's friend link, so Messages shows a card that opens "Add Sam as
/// a friend?"; without one, only the image goes.
public struct ShareSheet: View {
    private let moment: ShareMoment

    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @Query private var athletes: [Athlete]
    @State private var size: ShareCard.Size = .square
    @State private var backdrop: ShareCard.Backdrop = .blue
    @State private var weights = true
    /// The card drawn once per choice, never in `body`.
    @State private var image: Image?

    public init(moment: ShareMoment) {
        self.moment = moment
    }

    private var name: String { athletes.first.map { FriendsText.firstName($0.displayName) } ?? "" }
    private var link: String? { states.first?.link?.url }
    private var card: ShareCard {
        ShareCard(moment: moment, name: name, size: size, backdrop: backdrop, weights: weights)
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    card
                        .scaleEffect(size == .square ? 0.8 : 0.5)
                        .frame(height: size == .square ? 288 : 320)
                        .frame(maxWidth: .infinity)
                        .clipShape(.rect(cornerRadius: Radius.md))
                        .accessibilityElement(children: .combine)
                }
                .listRowBackground(Color.clear)
                Section {
                    Picker("Size", selection: $size) {
                        Text("Square").tag(ShareCard.Size.square)
                        Text("Story").tag(ShareCard.Size.story)
                    }
                    Picker("Colour", selection: $backdrop) {
                        Text("Blue").tag(ShareCard.Backdrop.blue)
                        Text("Black").tag(ShareCard.Backdrop.black)
                    }
                    Toggle("Show weights", isOn: $weights)
                } footer: {
                    Text(link == nil ? "Sends the image." : "Sends the image and your friend link.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Share")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .task(id: "\(size)\(backdrop)\(weights)\(name)") { draw() }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Close", systemImage: "xmark") { dismiss() }
        }
        ToolbarItem(placement: .primaryAction) {
            if let image {
                let preview = SharePreview(moment.title, image: image)
                if let link, let url = URL(string: link) {
                    ShareLink(item: image, message: Text(url.absoluteString), preview: preview) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                } else {
                    ShareLink(item: image, preview: preview) { Label("Share", systemImage: "square.and.arrow.up") }
                }
            }
        }
    }

    private func draw() {
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        image = renderer.uiImage.map { Image(uiImage: $0) }
    }
}
