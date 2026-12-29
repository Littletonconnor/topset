import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training
import UIKit
import UniformTypeIdentifiers

/// Share a workout or a PR: the picture as friends will see it, a swipe to the
/// PR when there is one, Show weights, and one button that opens a message
/// with the picture already in it. The picture goes alone, with no link and no
/// words beside it. It can also go to a story, onto the clipboard, to any other
/// app, or with an account as a link instead.
public struct ShareSheet: View {
    private let moments: [ShareMoment]
    private let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var athletes: [Athlete]
    /// The moment in front, by its place in `moments`.
    @State private var picked: Int? = 0
    @State private var weights = true
    @State private var gym: GymInput?
    /// The picture in front, drawn once it has come to rest so that Send never waits for it.
    @State private var drawn: (image: ShareImage, png: Data)?
    /// What to do with the picture once it is drawn, when the lifter taps before it is.
    @State private var wanted: Wanted?
    @State private var texting: PictureMessage?
    @State private var sending: SharedLink?
    @State private var naming = false
    @State private var copied: ShareImage?

    /// - Parameters:
    ///   - moments: what the lifter can share, the one shown first in front; never empty.
    ///   - sync: sends what a link shows.
    public init(moments: [ShareMoment], sync: SyncService) {
        self.moments = moments
        self.sync = sync
    }

    private var name: String { athletes.first.map { FriendsText.firstName($0.displayName) } ?? "" }
    private var front: ShareMoment? {
        let index = picked ?? 0
        return moments.indices.contains(index) ? moments[index] : nil
    }

    public var body: some View {
        NavigationStack {
            page
                .scrollBounceBehavior(.basedOnSize)
                .background(Palette.bg)
                .navigationTitle("Share")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
                .safeAreaBar(edge: .bottom) {
                    if let front { dock(image(front)).padding(.horizontal, Space.s4).padding(.bottom, Space.s2) }
                }
                .sheet(item: $texting) { MessageSheet($0) { texted(sent: $0) } }
                .sheet(item: $sending) { link in
                    LinkShareSheet(link) { keep($0, for: link.url) }
                }
                .asksFirstName(isPresented: $naming) { name in
                    if let athlete = athletes.first { Profile(context: context).setName(name, for: athlete) }
                } then: {
                    if let front { sendLink(front) }
                }
                .onAppear { gym = WorkoutLog(context: context).gym }
                .task(id: front.map { Drawing(image: image($0), wanted: wanted) }) { await draw() }
        }
    }

    private var page: some View {
        ScrollView {
            VStack(spacing: Space.s4) {
                SharePager(moments: moments, picked: $picked) { card($0) }
                if let front {
                    Toggle("Show weights", isOn: $weights)
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: HitTarget.button)
                        .cardSurface()
                        .padding(.horizontal, Space.s4)
                    ways(front).padding(.horizontal, Space.s4)
                }
            }
            .padding(.vertical, Space.s3)
        }
    }

    /// Sent: nothing is left to do here. Cancelled: back to the picture.
    private func texted(sent: Bool) {
        texting = nil
        guard sent else { return }
        Diagnostics.note("picture sent in a message", area: "share")
        dismiss()
    }

    private func scene(_ moment: ShareMoment) -> LinkScene { moment.linkScene(weights: weights, gym: gym) }
    private func card(_ moment: ShareMoment) -> ShareCard {
        ShareCard(moment: moment, scene: scene(moment), name: name, weights: weights)
    }
    private func image(_ moment: ShareMoment, _ size: ShareCard.Size = .post) -> ShareImage {
        ShareImage(moment: moment, scene: scene(moment), name: name, size: size, weights: weights)
    }

    @ViewBuilder
    private func dock(_ image: ShareImage) -> some View {
        if MessageSheet.isReady {
            PrimaryButton("Send in Messages", systemImage: "message.fill") {
                use(image, for: .message)
            }
        } else {
            PrimaryPictureLink("Share", picture: image)
        }
    }

    /// The other ways to send it, beside each other.
    private func ways(_ moment: ShareMoment) -> some View {
        let image = image(moment)
        return HStack(alignment: .top, spacing: Space.s2) {
            PictureShareLink(picture: self.image(moment, .story)) {
                ShareWay("Story", systemImage: "rectangle.portrait")
            }
            if athletes.first?.hasAccount == true, moment.workoutID != nil {
                Button {
                    sendLink(moment)
                } label: {
                    ShareWay("Link", systemImage: "link")
                }
            }
            Button {
                use(image, for: .clipboard)
            } label: {
                ShareWay(
                    copied == image ? "Copied" : "Copy", systemImage: copied == image ? "checkmark" : "doc.on.doc")
            }
            PictureShareLink(picture: image) { ShareWay("Other apps", systemImage: "square.and.arrow.up") }
        }
        .buttonStyle(.plain)
    }

    /// Its title says whose workout it is, so a lifter who hasn't said gives a first name on the way.
    private func sendLink(_ moment: ShareMoment) {
        guard athletes.first?.isUnnamed != true else {
            naming = true
            return
        }
        sending = SharedLink(
            url: LinkBook(context: context).newWorkoutLink(), title: moment.linkTitle(from: name),
            scene: scene(moment))
    }

    private func keep(_ picture: Data?, for link: URL) {
        guard let front else { return }
        LinkBook(context: context).keep(picture, for: link, showing: front, weights: weights)
        sync.schedule(after: .zero)
    }
}

/// Drawing the picture, and sending it once it is drawn.
extension ShareSheet {
    /// Never draws here: a tap sooner than the picture asks for it, and the sheet answers the tap first.
    private func use(_ image: ShareImage, for way: Wanted.Way) {
        if let drawn, drawn.image == image {
            send(drawn.png, of: image, by: way)
        } else {
            wanted = Wanted(image: image, way: way)
        }
    }

    private func draw() async {
        guard let front else { return }
        let image = image(front)
        // A tap on a picture that has since changed asks for nothing.
        let way = wanted?.image == image ? wanted?.way : nil
        if drawn?.image != image {
            // Drawing takes the main actor for a moment, so swiping and the switch settle first, or a tap shows.
            try? await Task.sleep(for: .milliseconds(way == nil ? 500 : 50))
            guard !Task.isCancelled else { return }
            let png = try? await image.png()
            // Another picture or a tap came meanwhile, and has a drawing of its own under way.
            guard !Task.isCancelled else { return }
            if let png { drawn = (image, png) }
        }
        wanted = nil
        if let way, let drawn, drawn.image == image { send(drawn.png, of: image, by: way) }
    }

    private func send(_ png: Data, of image: ShareImage, by way: Wanted.Way) {
        switch way {
        case .message: texting = PictureMessage(png: png)
        case .clipboard:
            UIPasteboard.general.setData(png, forPasteboardType: UTType.png.identifier)
            copied = image
            Diagnostics.note("picture copied", area: "share")
        }
    }
}

/// A tap that came before its picture was drawn.
private struct Wanted: Equatable {
    enum Way { case message, clipboard }
    let image: ShareImage
    let way: Way
}

/// The picture to draw, and whether a tap is waiting on it: either one changing starts the drawing over.
private struct Drawing: Equatable {
    let image: ShareImage
    let wanted: Wanted?
}

/// One other way to send a picture: a round icon over its name.
private struct ShareWay: View {
    private let title: LocalizedStringKey
    private let systemImage: String

    init(_ title: LocalizedStringKey, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }

    var body: some View {
        VStack(spacing: Space.s1) {
            Image(systemName: systemImage)
                .font(.title3)
                .inFixedShape()
                .frame(width: 54, height: 54)
                .background(Palette.surface1, in: .circle)
            Text(title).font(.topsetFootnote).maxLines(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(Palette.ink)
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
    }
}
