import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// What friends see: your card as they see it, over the switches for every friend and for friends
/// of friends. The weights go with the lifts, so Strength covers both.
/// A switch saves on the phone at once and syncs behind it.
struct FriendSharingScreen: View {
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @Query private var athletes: [Athlete]
    @State private var days = 0
    private let photo = ProfilePhoto.shared

    private var sharing: FriendSharingRecord { states.first?.sharing ?? .defaults }

    var body: some View {
        Form {
            Section("Your card") {
                SharingPreview(
                    tab: states.first?.tab ?? .empty, sharing: sharing,
                    showsPhoto: FriendsBook.showsPhoto(states.first, hasPhoto: photo.jpeg != nil),
                    name: athletes.first?.displayName ?? "", days: days)
            }
            Section {
                photoToggle
                if states.first?.lifters != nil { findPeopleToggle }
                friendsOfFriendsToggle
                toggle(
                    "Days trained",
                    detail:
                        "Each workout’s name and day, and how far and how long your cardio went, for the last 3 months",
                    \.days)
                toggle(
                    "Strength", detail: "The lifts in each workout, the weight and reps of every set, and your level",
                    \.strength)
            } footer: {
                Text(
                    "Your body weight, age, heart rate, routes and notes are never shared, and no AI ever reads your friends’ training."
                )
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .onAppear {
            days = OwnWeek.read(in: context).days.count
            // The switch says it is on, which is as clear as the card on Today.
            let book = FriendsBook(context: context)
            book.toldAboutFriendsOfFriends()
            book.toldAboutFindPeople()
        }
        .navigationTitle("What friends see")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func toggle(
        _ title: LocalizedStringKey, detail: LocalizedStringKey, _ key: WritableKeyPath<FriendSharingRecord, Bool>
    ) -> some View {
        Toggle(isOn: binding(key)) {
            label(title, detail: detail)
        }
        .frame(minHeight: HitTarget.min)
    }

    private var photoToggle: some View {
        let hasPhoto = photo.jpeg != nil
        return Toggle(
            isOn: Binding(
                get: { FriendsBook.showsPhoto(states.first, hasPhoto: hasPhoto) },
                set: { on in
                    FriendsBook(context: context).setShowsPhoto(on, hasPhoto: hasPhoto)
                    sync.schedule()
                })
        ) {
            label(
                "Profile photo",
                detail: hasPhoto
                    ? "Beside your name, wherever it shows" : "Beside your name, once you add one in Account")
        }
        .frame(minHeight: HitTarget.min)
    }

    /// On until the lifter turns it off, though nobody finds them before they have been told.
    private var friendsOfFriendsToggle: some View {
        foundToggle(
            "Friends of friends",
            detail:
                "They find you on your friends’ pages by name and photo, and can ask to add you. They see your training only once you say yes",
            \.friendsOfFriends)
    }

    private var findPeopleToggle: some View {
        foundToggle(
            "Find people",
            detail: "Everyone on Topset sees your first name and last initial, and can ask to add you", \.listed)
    }

    private func foundToggle(
        _ title: LocalizedStringKey, detail: LocalizedStringKey,
        _ key: WritableKeyPath<FriendSharingRecord, FriendSharingRecord.Found>
    ) -> some View {
        Toggle(
            isOn: Binding(
                get: { sharing[keyPath: key] != .off },
                set: { on in
                    var changed = sharing
                    changed[keyPath: key] = on ? .on : .off
                    FriendsBook(context: context).setSharing(changed)
                    sync.schedule()
                })
        ) {
            label(title, detail: detail)
        }
        .frame(minHeight: HitTarget.min)
    }

    private func label(_ title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.topsetBody).foregroundStyle(Palette.ink)
            Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    /// The switches with one of them moved. Turning Days or Strength on also turns on the workouts an
    /// older version of the app had a switch for, so they are never kept off with no way back, and Strength
    /// brings the weights its words name.
    static func switched(
        _ sharing: FriendSharingRecord, _ key: WritableKeyPath<FriendSharingRecord, Bool>, on: Bool
    ) -> FriendSharingRecord {
        var changed = sharing
        changed[keyPath: key] = on
        if (changed.strength && !sharing.strength) || (changed.days && !sharing.days) { changed.workouts = true }
        if changed.strength && !sharing.strength { changed.weights = true }
        return changed
    }

    private func binding(_ key: WritableKeyPath<FriendSharingRecord, Bool>) -> Binding<Bool> {
        Binding(
            get: { sharing[keyPath: key] },
            set: { on in
                FriendsBook(context: context).setSharing(Self.switched(sharing, key, on: on))
                sync.schedule()
            })
    }
}
