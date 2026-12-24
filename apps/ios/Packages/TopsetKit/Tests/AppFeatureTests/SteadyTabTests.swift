#if canImport(UIKit)
    import Foundation
    import SwiftUI
    import Testing
    import UIKit

    @testable import AppFeature

    @Observable
    private final class Probe {
        var parentState = 0
        var tabState = 0
        @ObservationIgnored var counts: [String: Int] = [:]
        @ObservationIgnored let inputs = TabInputs(
            now: Date(timeIntervalSince1970: 1_797_100_000), athleteID: "ath_1", reduceMotion: false)

        func built(_ name: String) { counts[name, default: 0] += 1 }
        func text(_ name: String) -> Text {
            built(name)
            return Text(verbatim: "\(tabState)")
        }
        func plainText(_ name: String) -> Text {
            built(name)
            return Text(verbatim: "still")
        }
    }

    private struct ClosureTab: View, Equatable {
        let key: Int
        let content: () -> Text
        var body: some View { content() }
        nonisolated static func == (lhs: Self, rhs: Self) -> Bool { lhs.key == rhs.key }
    }

    private struct ReferenceTab: View {
        let inputs: TabInputs
        let probe: Probe
        var body: some View { probe.text("reference") }
    }

    private struct Parent: View {
        let probe: Probe

        var body: some View {
            probe.built("parent")
            let state = probe.parentState
            return VStack {
                Text(verbatim: "\(state)")
                SteadyTab(inputs: probe.inputs) { probe.text("steady.equatable") }.equatable()
                SteadyTab(inputs: probe.inputs) { probe.text("steady.bare") }
                SteadyTab(inputs: probe.inputs) { probe.plainText("steady.noObservable") }.equatable()
                ClosureTab(key: 1) { probe.text("closure.equatable") }.equatable()
                ClosureTab(key: 1) { probe.text("closure.bare") }
                ReferenceTab(inputs: probe.inputs, probe: probe)
            }
        }
    }

    @MainActor
    @Suite("Steady tab")
    struct SteadyTabTests {
        @Test("measures which tabs are built again when only their parent changed")
        func measure() throws {
            let probe = Probe()
            let made = (UIWindow.self as NSObject.Type).init()
            let window = try #require(made as? UIWindow)
            window.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
            window.rootViewController = UIHostingController(rootView: Parent(probe: probe))
            window.makeKeyAndVisible()
            defer { window.isHidden = true }
            var report: [String] = []
            for round in 0..<5 {
                if round > 0, round < 4 { probe.parentState += 1 }
                if round == 4 { probe.tabState += 1 }
                for _ in 0..<40 { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02)) }
                let counts = probe.counts.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }
                report.append("round \(round): " + counts.joined(separator: " "))
            }
            Issue.record("\(report.joined(separator: " | "))")
        }
    }
#endif
