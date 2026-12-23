import Contracts
import DesignSystem
import Store
import SwiftUI

/// Friends, one row each: what they did last and Cheer beside it. A row
/// opens that workout, or the friend's page while they have shared none.
/// Past the first few, "All friends" opens the whole list.
struct FriendNewsSection: View {
    static let shown = 6

    let tab: FriendsTabRecord
    let week: FriendsWeek
    let onOpen: (FriendWorkoutRecord) -> Void
    let onCheer: (FriendWorkoutRecord) -> Void

    @State private var cheers = 0
    /// The friend just cheered: a line under their row says where the cheer goes.
    @State private var cheered: String?

    var body: some View {
        let news = FriendNews.all(tab)
        VStack(spacing: 0) {
            ForEach(Array(news.prefix(Self.shown).enumerated()), id: \.element.id) { index, item in
                if index > 0 { Divider().padding(.leading, 68) }
                row(item)
                if cheered == item.id, item.workout?.cheered == true {
                    CheerWaitsLine(name: item.name).motionTransition(.fade)
                }
            }
            if news.count > Self.shown {
                Divider().padding(.leading, Space.s4)
                SeeAllRow(title: String(localized: "All \(news.count) friends"), route: FriendsListRoute())
            }
        }
        .cardSurface()
        .cue(.lightTap, trigger: cheers)
    }

    private func row(_ item: FriendNews) -> some View {
        Group {
            if let workout = item.workout {
                SideBySide {
                    Button {
                        onOpen(workout)
                    } label: {
                        words(item)
                    }
                    .buttonStyle(.plain)
                } trailing: {
                    CheerButton(workout: workout) {
                        if !workout.cheered { cheers += 1 }
                        Motion.animate(.layout) { cheered = workout.cheered ? nil : item.id }
                        onCheer(workout)
                    }
                }
            } else {
                NavigationLink(value: FriendPageRoute(friendID: item.id)) {
                    HStack(spacing: Space.s2) {
                        words(item)
                        Chevron()
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s1)
    }

    private func words(_ item: FriendNews) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: item.id, name: item.friend.displayName, color: week.colors[item.id])
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(1)
                Group {
                    if let line = item.line() { Text(verbatim: line) }
                    if let best = item.best {
                        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                            NewBestMark(.star)
                            Text(verbatim: best)
                        }
                    }
                }
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .maxLines(2)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// "Waiting for Riley’s next workout, walk or run", under a row just cheered.
private struct CheerWaitsLine: View {
    let name: String

    var body: some View {
        Label("Waiting for \(name)’s next workout, walk or run", systemImage: "hands.clap.fill")
            .font(.topsetFootnote)
            .foregroundStyle(Palette.onAccentTint)
            .padding(Space.s3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.accentTint, in: .rect(cornerRadius: Radius.md))
            .padding(.leading, 68)
            .padding(.trailing, Space.s4)
            .padding(.bottom, Space.s3)
    }
}
