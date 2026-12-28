import DesignSystem
import SwiftUI

/// The closest of the challenges that start themselves, on Friends: everyone in its picture and how the lifter
/// stands, in the sky. It opens its page.
struct AutomaticCard: View {
    let automatic: Automatic
    /// "2026-12-24".
    let today: String

    var body: some View {
        NavigationLink(value: AutomaticRoute(kind: automatic.kind)) {
            PictureCardWords(
                title: AutomaticText.title(automatic, today: today),
                detail: AutomaticText.detail(automatic, today: today),
                picture: RaceCard.pictureUnderWords(automatic.picture)
            ) { place, light in
                RacePicture(
                    kind: automatic.picture, sides: automatic.pictured, game: automatic.game, place: place,
                    light: light,
                    faceSize: 30)
            }
        }
        .buttonStyle(.plain)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }
}

/// The way to the page of switches, under the challenges.
struct AutomaticLink: View {
    /// "3 on".
    let value: String

    var body: some View {
        NavigationLink(value: AutomaticListRoute()) {
            HStack(spacing: Space.s3) {
                Image(systemName: "repeat")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink2)
                    .inFixedShape()
                    .frame(width: 28)
                    .accessibilityHidden(true)
                SideBySide {
                    Text("Automatic challenges").font(.topsetBody).foregroundStyle(Palette.ink)
                } trailing: {
                    Text(verbatim: value).font(.topsetBody).foregroundStyle(Palette.ink2)
                }
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}
