import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Share a workout or a PR: the picture as it will look, its size and
/// background, and Show weights; then the system share sheet. A workout with a
/// new best offers both, the workout first. The picture goes alone, with no link
/// and no words beside it. With an account it can go as a link instead, which Messages
/// shows as a scene of the workout and anyone can open; a workout can go as text too.
public struct ShareSheet: View {
    private let moments: [ShareMoment]
    private let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var athletes: [Athlete]
    /// The moment picked, by its place in `moments`.
    @State private var picked = 0
    @State private var size: ShareCard.Size = .square
    @State private var background: ShareCard.Background = .white
    @State private var weights = true
    @State private var sending: SharedLink?
    @State private var naming = false

    /// - Parameters:
    ///   - moments: what the lifter can share, the one shown first in front; never empty.
    ///   - sync: sends what a link shows.
    public init(moments: [ShareMoment], sync: SyncService) {
        self.moments = moments
        self.sync = sync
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
            .sheet(item: $sending) { link in
                LinkShareSheet(link) { keep($0, for: link.url) }
            }
            .asksFirstName(isPresented: $naming) { name in
                if let athlete = athletes.first { Profile(context: context).setName(name, for: athlete) }
            } then: {
                sendLink(moments[picked])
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
        Section {
            if athletes.first?.hasAccount == true, moment.workoutID != nil {
                Button("Share as link", systemImage: "link") { sendLink(moment) }
            }
            if case .workout(let workout) = moment {
                ShareLink(item: workout.text(weights: weights)) {
                    Label("Share as text", systemImage: "text.alignleft")
                }
            }
        }
    }

    /// Its title says whose workout it is, so a lifter who hasn't said gives a first name on the way.
    private func sendLink(_ moment: ShareMoment) {
        guard athletes.first?.isUnnamed != true else {
            naming = true
            return
        }
        sending = SharedLink(
            url: LinkBook(context: context).newWorkoutLink(), title: moment.linkTitle(from: name),
            scene: moment.linkScene(weights: weights, gym: WorkoutLog(context: context).gym))
    }

    private func keep(_ picture: Data?, for link: URL) {
        LinkBook(context: context).keep(picture, for: link, showing: moments[picked], weights: weights)
        sync.schedule(after: .zero)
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
