import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Share a workout or a PR: the picture as it will look, its size and
/// background, and Show weights; then the system share sheet. A workout with a
/// new best offers both, the workout first, and a workout can go as text instead.
/// Only the picture goes, with no link and no words beside it: a friend link is
/// sent from Add friends, where sending it is the point.
public struct ShareSheet: View {
    private let moments: [ShareMoment]

    @Environment(\.dismiss) private var dismiss
    @Query private var athletes: [Athlete]
    /// The moment picked, by its place in `moments`.
    @State private var picked = 0
    @State private var size: ShareCard.Size = .square
    @State private var background: ShareCard.Background = .white
    @State private var weights = true

    /// - Parameter moments: what the lifter can share, the one shown first in front; never empty.
    public init(moments: [ShareMoment]) {
        self.moments = moments
    }

    private var name: String { athletes.first.map { FriendsText.firstName($0.displayName) } ?? "" }
    private func card(_ moment: ShareMoment) -> ShareCard {
        ShareCard(moment: moment, name: name, size: size, background: background, weights: weights)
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
                        Text(Self.title(moments[index])).tag(index)
                    }
                }
                .pickerStyle(.segmented)
                .listRowSeparator(.hidden)
            }
            card(moment)
                .clipShape(.rect(cornerRadius: Radius.xl))
                .overlay { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.separator) }
                .scaleEffect(size == .square ? 0.8 : 0.5)
                .frame(height: size == .square ? 288 : 320)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
        }
        .listRowBackground(Color.clear)
        Section {
            Picker("Size", selection: $size) {
                Text("Square").tag(ShareCard.Size.square)
                Text("Story").tag(ShareCard.Size.story)
            }
            Picker("Background", selection: $background) {
                Text("White").tag(ShareCard.Background.white)
                Text("Black").tag(ShareCard.Background.black)
            }
            Toggle("Show weights", isOn: $weights)
        }
        if case .workout(let workout) = moment {
            Section {
                ShareLink(item: workout.text(weights: weights)) {
                    Label("Share as text", systemImage: "text.alignleft")
                }
            }
        }
    }

    private static func title(_ moment: ShareMoment) -> LocalizedStringKey {
        switch moment {
        case .workout: "Workout"
        case .best: "PR"
        }
    }

    private func imageLink(_ moment: ShareMoment) -> some View {
        PictureShareLink(
            picture: ShareImage(moment: moment, name: name, size: size, background: background, weights: weights)
        ) {
            Label("Share", systemImage: "square.and.arrow.up")
        }
    }
}
