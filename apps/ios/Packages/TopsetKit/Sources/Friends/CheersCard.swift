import Contracts
import DesignSystem
import Store
import SwiftUI

/// Who cheered your newest workout, at the top of Friends, each with Cheer
/// back on their own newest workout. No words, only the cheer.
struct CheersCard: View {
    let cheers: CheersText
    let onCheer: (FriendWorkoutRecord) -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(verbatim: cheers.line)
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                ForEach(cheers.backs) { back in row(back) }
            }
        }
    }

    private func row(_ back: CheersText.Back) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: back.id, name: back.fullName, me: false, size: 32)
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
