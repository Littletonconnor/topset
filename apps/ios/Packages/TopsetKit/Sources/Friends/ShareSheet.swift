import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Share a moment: the card as it will look, its size and background, and Show
/// weights; then the system share sheet. A workout with a new best offers
/// both, the workout first, and a card that lists lifts can go as text instead. With an account the share carries
/// the lifter's friend link, so Messages shows a card that opens "Add Sam as
/// a friend?"; without one, only the image goes.
public struct ShareSheet: View {
    private let moments: [ShareMoment]

    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @Query private var athletes: [Athlete]
    /// The moment picked, by its place in `moments`.
    @State private var picked = 0
    @State private var size: ShareCard.Size = .square
    @State private var backdrop: ShareCard.Backdrop = .sunset
    @State private var weights = true

    /// - Parameter moments: what the lifter can share, the one shown first in front; never empty.
    public init(moments: [ShareMoment]) {
        self.moments = moments
    }

    private var name: String { athletes.first.map { FriendsText.firstName($0.displayName) } ?? "" }
    private var link: String? { states.first?.link?.url }
    private func card(_ moment: ShareMoment) -> ShareCard {
        ShareCard(moment: moment, name: name, size: size, backdrop: backdrop, weights: weights)
    }

    public var body: some View {
        NavigationStack {
            Form {
                if moments.indices.contains(picked) { content(moments[picked]) }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Share")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                if moments.indices.contains(picked) {
                    ToolbarItem(placement: .primaryAction) { imageLink(moments[picked]) }
                }
            }
        }
    }

    @ViewBuilder
    private func content(_ moment: ShareMoment) -> some View {
        Section {
            if moments.count > 1 {
                Picker("Share", selection: $picked) {
                    ForEach(moments.indices, id: \.self) { index in
                        Text(moments[index].kind == .best ? "New best" : "Workout").tag(index)
                    }
                }
                .pickerStyle(.segmented)
                .listRowSeparator(.hidden)
            }
            card(moment)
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
            Picker("Background", selection: $backdrop) {
                Text("Sunset").tag(ShareCard.Backdrop.sunset)
                Text("Night").tag(ShareCard.Backdrop.night)
                Text("Blue").tag(ShareCard.Backdrop.blue)
                Text("Black").tag(ShareCard.Backdrop.black)
            }
            // A recap's card holds no weight to hide.
            if moment.kind != .month, moment.kind != .year { Toggle("Show weights", isOn: $weights) }
        } footer: {
            Text(link == nil ? "Sends the image." : "Sends the image and your friend link.")
        }
        if moment.isList {
            Section {
                ShareLink(item: moment.text(weights: weights)) {
                    Label("Share as text", systemImage: "text.alignleft")
                }
            }
        }
    }

    /// The system share sheet with the card's image, and the friend link when there is one.
    @ViewBuilder
    private func imageLink(_ moment: ShareMoment) -> some View {
        let item = ShareImage(moment: moment, name: name, size: size, backdrop: backdrop, weights: weights)
        let preview = SharePreview("\(moment.kicker) · \(moment.title)")
        if let link, let url = URL(string: link) {
            ShareLink(item: item, message: Text(url.absoluteString), preview: preview) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
        } else {
            ShareLink(item: item, preview: preview) { Label("Share", systemImage: "square.and.arrow.up") }
        }
    }
}
