import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// "Add Sam as a friend?", from someone who found you in a friend's list: the friends you share, and what each of you
/// sees after a yes. Either answer closes it; closing it without one leaves it waiting.
struct FriendAskSheet: View {
    let ask: FriendAskRecord
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    /// Asking the lifter's name before their new friend sees it.
    @State private var naming = false

    private var firstName: String { FriendsText.firstName(ask.displayName) }

    var body: some View {
        NavigationStack {
            Group {
                if naming, let athlete = athletes.first {
                    FirstNameAsk(
                        detail: String(localized: "\(firstName) sees it beside your workouts."),
                        button: String(localized: "Add \(firstName)")
                    ) { given in
                        Profile(context: context).setName(given, for: athlete)
                        answer(yes: true)
                    }
                } else {
                    // Larger text scrolls instead of being cut short.
                    ViewThatFits(in: .vertical) {
                        page
                        ScrollView { page }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
    }

    private var page: some View {
        VStack(spacing: Space.s4) {
            TrainingTogether(friend: .init(id: ask.athleteID, name: ask.displayName))
                .frame(minHeight: 90, maxHeight: 170)
                .clipShape(.rect(cornerRadius: Radius.xl))
            Spacer(minLength: 0)
            VStack(spacing: Space.s2) {
                Text("Add \(ask.displayName) as a friend?").font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(
                    verbatim: FriendAskText.detail(ask, sharesWeights: FriendsState.nextFriendSeesWeights(states.first))
                )
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink2)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            VStack(spacing: Space.s2) {
                PrimaryButton("Add \(firstName)", detail: nil) {
                    if athletes.first?.isUnnamed == true { naming = true } else { answer(yes: true) }
                }
                SecondaryButton("Not now") { answer(yes: false) }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s5)
    }

    private func answer(yes: Bool) {
        FriendsBook(context: context).answer(ask, yes: yes)
        sync.schedule()
        dismiss()
    }
}
