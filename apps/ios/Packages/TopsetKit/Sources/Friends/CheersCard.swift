import Contracts
import DesignSystem
import Store
import SwiftUI

/// Who cheered your newest workout, at the top of Friends: their faces with
/// you on that lift, each with Cheer back on their own newest workout. No words, only the cheer.
struct CheersCard: View {
    let cheers: CheersText
    let colors: [String: PlateColor]
    let onCheer: (FriendWorkoutRecord) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if typeSize.isAccessibilitySize {
                line(Palette.ink)
            } else {
                let light = TrailLight(at: .now)
                LiftScene(FriendScene.exerciseID(cheers.mine), light: light, across: 0.78)
                    .frame(height: 124)
                    .overlay(alignment: .topLeading) { line(light.ink).padding(.trailing, 124) }
            }
            VStack(alignment: .leading, spacing: Space.s3) {
                ForEach(cheers.backs) { back in row(back) }
            }
            .padding(Space.s4)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private func line(_ ink: Color) -> some View {
        Text(verbatim: cheers.line)
            .font(.topsetTitle3)
            .foregroundStyle(ink)
            .padding([.horizontal, .top], Space.s4)
    }

    private func row(_ back: CheersText.Back) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: back.id, name: back.fullName, me: false, color: colors[back.id])
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: back.name).font(.topsetBody).foregroundStyle(Palette.ink)
                    if let workout = back.workout {
                        Text(verbatim: "\(workout.name) · \(FriendsText.day(workout.localDate))")
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                            .maxLines(1)
                    }
                }
            } trailing: {
                if let workout = back.workout {
                    if workout.cheered {
                        Label("Cheered", systemImage: "hands.clap.fill")
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                    } else {
                        Button("Cheer back", systemImage: "hands.clap") { onCheer(workout) }
                            .buttonStyle(.pill)
                    }
                }
            }
        }
        .frame(minHeight: HitTarget.min)
    }
}
