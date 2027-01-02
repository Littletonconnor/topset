import Contracts
import DesignSystem
import SwiftUI

/// Someone a friend knows: their face, name and the friends you share, with Add, Asked once you have, or Friends.
struct TheirFriendRow: View {
    let person: FriendOfFriendRecord
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            HStack(spacing: Space.s3) {
                FriendFace(id: person.athleteID, name: person.displayName)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: person.displayName).font(.topsetBody).foregroundStyle(Palette.ink)
                    if let also = TheirFriends.also(person) {
                        Text(verbatim: also).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .maxLines(2)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            if person.standing == .friend {
                Text("Friends").font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink2)
                    .accessibilityLabel(Text("Friends with \(person.displayName)"))
            } else if person.standing == .asked {
                Text("Asked").font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink2)
                    .accessibilityLabel(Text("Asked \(person.displayName)"))
            } else {
                Button("Add", action: onAdd).buttonStyle(.pillProminent)
                    .accessibilityLabel(Text("Add \(person.displayName)"))
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
    }
}

/// A friend you share, which opens their page, or you.
struct SharedFriendRow: View {
    let person: FriendOfFriendRecord
    let color: PlateColor?

    var body: some View {
        if person.standing == .me {
            row(name: String(localized: "You"), opens: false)
        } else {
            NavigationLink(value: FriendPageRoute(friendID: person.athleteID)) {
                row(name: person.displayName, opens: true)
            }
            .buttonStyle(.plain)
        }
    }

    private func row(name: String, opens: Bool) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(
                id: person.athleteID, name: person.displayName, me: person.standing == .me, color: color)
            Text(verbatim: name).font(.topsetBody).foregroundStyle(Palette.ink).maxLines(2)
            Spacer(minLength: 0)
            if opens { Chevron() }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
