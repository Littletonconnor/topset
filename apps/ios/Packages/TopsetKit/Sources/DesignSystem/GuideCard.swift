import SwiftUI

/// The guide's floating card: a sleeve with a plate for each page done, a
/// title, two short sentences, and Back and Next. It wears the night sky in light and dark
/// mode, so it never reads as part of the screen it talks about. Next is grey until the
/// page's thing was tried, then blue, and works either way. Over the keypad
/// it keeps its words and Close, with no Back or Next.
struct GuideCard: View {
    let practice: Practice
    let card: Practice.Card
    /// The keypad is up: the words alone, at the top of the screen.
    var isCompact = false

    /// The way out, softer than the words.
    private static let quiet = TrailLight.night.ink.opacity(0.8)
    /// Back, and Next before the page was tried: solid, so the hills don't show through the words.
    private static let waiting = TrailLight.night.far.shade

    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack {
                PracticePlates(done: card.done, current: card.page)
                Spacer(minLength: Space.s2)
                Button(action: practice.onLeave) {
                    Text(verbatim: card.leave).font(.topsetCallout).foregroundStyle(Self.quiet)
                        .frame(minWidth: HitTarget.min, minHeight: HitTarget.min, alignment: .trailing)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("guide-leave")
            }
            .frame(minHeight: HitTarget.min)
            Text(verbatim: card.title)
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
                .accessibilityValue(Text(verbatim: card.step))
            Text(verbatim: card.text)
                .font(.topsetBody)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if !isCompact { buttons.padding(.top, Space.s3) }
        }
        .padding(.horizontal, Space.s5)
        .padding(.bottom, isCompact ? Space.s5 : Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Past this size the card would hide the control it points at.
        .dynamicTypeSize(...(isCompact ? DynamicTypeSize.xxLarge : .accessibility2))
        .onChange(of: card.title) { _, title in
            // Each result is read out; VoiceOver is already on the title when the page opens.
            AccessibilityNotification.Announcement("\(title). \(card.text)").post()
        }
        .onAppear { titleFocused = true }
    }

    private var buttons: some View {
        HStack(spacing: Space.s2) {
            if card.hasBack {
                Button(action: practice.onBack) {
                    Image(systemName: "chevron.left")
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                        .frame(width: HitTarget.button, height: HitTarget.button)
                        .background(Self.waiting, in: .circle)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            }
            Button(action: practice.onNext) {
                Text(verbatim: card.next)
                    .font(.topsetHeadline)
                    .foregroundStyle(card.isTried ? Palette.onAccent : Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.button)
                    .background(card.isTried ? Palette.accent : Self.waiting, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .motion(.tap, value: card.isTried)
            .accessibilityIdentifier("guide-next")
        }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach([false, true], id: \.self) { isTried in
            GuideCard(
                practice: Practice(),
                card: Practice.Card(
                    step: "3 of 5", done: [true, true, isTried, false, false], page: 2,
                    words: isTried
                        ? ("Too light, so it went up", "You had 4 or more left, so your next sets go up.")
                        : ("Say how hard it was", "Tap Add reps left. It sets whether your next sets go up or down."),
                    isTried: isTried, hasBack: true, buttons: .init(next: "Next", leave: "Close"))
            )
            .background { GuideCardSky(hills: 70).clipShape(.rect(cornerRadius: Radius.dock)) }
            .environment(\.colorScheme, .dark)
        }
    }
    .padding()
    .background(Palette.bg)
}
