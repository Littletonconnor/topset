import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// How strong the lifter is, one lift filling the screen: a rack with a bar
/// for each level, theirs in blue and friends on their own. It opens on the
/// lift trained last, a swipe goes to the one before, and search finds the rest.
/// It is all worked out on this phone, so it is complete without friends.
struct StrengthScreen: View {
    let sync: SyncService
    let onSignIn: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var states: [FriendsState]
    @Query private var athletes: [Athlete]
    @State private var own: OwnStrength?
    /// The pages, worked out when something they show changes, never in `body`.
    @State private var page = Page()
    /// A lift from search that isn't one of the last few trained.
    @State private var found: String?
    @State private var current: String?
    @State private var sheet: StrengthSheet?
    /// Goes up after a change to read again.
    @State private var changes = 0
    @State private var rated = 0

    private struct Page {
        var lifts: [LiftStanding] = []
        var details = LifterDetails()
        var colors: [String: PlateColor] = [:]
        var hasFriends = false
    }

    var body: some View {
        let light = TrailLight(at: .now)
        GeometryReader { proxy in
            let top = proxy.safeAreaInsets.top
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(page.lifts) { lift in
                        StrengthPage(
                            lift: lift, colors: page.colors, hasFriends: page.hasFriends, light: light, top: top,
                            onOpen: { sheet = $0 }, onRate: rate
                        )
                        .frame(width: proxy.size.width, height: proxy.size.height + top)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $current)
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .top)
        }
        .background(typeSize.isAccessibilitySize ? Palette.bg : light.ground)
        .navigationTitle("Strength")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if !typeSize.isAccessibilitySize {
                // In the sky's own ink: the app's is black on a night sky in light mode.
                ToolbarItem(placement: .principal) {
                    Text("Strength").font(.topsetHeadline).foregroundStyle(light.ink)
                }
            }
            ToolbarItem(placement: .bottomBar) {
                Button {
                    sheet = .search
                } label: {
                    Label("Search exercises", systemImage: "magnifyingglass")
                        .labelStyle(.titleAndIcon)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .cue(.selection, trigger: rated)
        .task(id: changes) {
            own = await OwnStrength.load(from: context.container)
            build()
        }
        .onChange(of: states.first?.version) { build() }
        .sheet(item: $sheet) { StrengthSheetView(sheet: $0, own: own, details: page.details, actions: actions) }
    }

    private var actions: StrengthSheetView.Actions {
        StrengthSheetView.Actions(
            sync: sync, colors: page.colors, onSignIn: onSignIn, onPick: open, onSaved: { changes += 1 })
    }

    private func build() {
        guard let own else { return }
        let athlete = athletes.first
        let tab = states.first?.tab ?? .empty
        let details = LifterDetails(
            name: athlete?.displayName ?? "", sex: athlete?.sex, bodyweightLb: own.bodyweightLb,
            birthYear: athlete?.birthYear)
        let lifts = StrengthLifts.pages(own, tab: tab, found: found).map { id in
            LiftStanding(id, own: own.lifts.first { $0.id == id }, details: details, tab: tab)
        }
        page = Page(
            lifts: lifts, details: details,
            colors: FriendsWeek.colors(tab.people).merging([LiftStanding.alone: .blue]) { $1 },
            hasFriends: tab.people.contains { !$0.me })
        if current == nil { current = lifts.first?.id }
    }

    /// Shows a lift from search: its page if it has one, else a new first page.
    private func open(_ id: String) {
        sheet = nil
        if !page.lifts.contains(where: { $0.id == id }) {
            found = id
            build()
        }
        current = id
    }

    /// One tap on how hard a set was, saved on the set itself.
    private func rate(_ set: OwnStrength.Unrated, rpe: Double) {
        rated += 1
        let log = WorkoutLog(context: context)
        guard let lift = log.rate(setID: set.setID, rpe: rpe) else { return }
        changes += 1
        Task { await log.refigure([lift]) }
    }
}

/// Which lifts have a page.
enum StrengthLifts {
    /// A swipe is for the last few; the rest are a search away.
    static let recent = 12

    /// The lift from search first when it isn't among the last few trained.
    /// Someone who hasn't logged one yet starts on their friends' lifts, or the bench press.
    static func pages(_ own: OwnStrength, tab: FriendsTabRecord, found: String?) -> [String] {
        var ids = own.lifts.prefix(recent).map(\.id)
        if ids.isEmpty { ids = tab.strength.map(\.exerciseID) }
        if ids.isEmpty { ids = ["barbell-bench-press"] }
        if let found, !ids.contains(found) { ids.insert(found, at: 0) }
        return ids
    }
}
