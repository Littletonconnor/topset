import Activities
import HistoryFiles
import SwiftUI
import UIKit

/// The share extension's entry point: Topset in another app's share sheet.
/// It saves the export to the App Group, reads it, and shows the lifter their
/// own numbers; the app brings the workouts in the next time it comes to the
/// front, because an extension can't open the app or its database. The
/// hand-off is `SharedImport` in `Activities`, the reader `HistoryFiles`.
final class ShareViewController: UIViewController {
    private let status = ShareStatus()

    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: ShareCard(status: status) { [weak self] in self?.finish() })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)

        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? []).flatMap { $0.attachments ?? [] }
        Task { await status.receive(providers) }
    }

    private func finish() {
        extensionContext?.completeRequest(returningItems: nil)
    }
}

@MainActor
@Observable
final class ShareStatus {
    enum Result: Equatable {
        case ready(HistoryFile.Glance)
        /// Saved, and read once Topset opens.
        case saved
        case notWorkouts(HistoryFile.Problem)
        case tooLarge
        case failed
    }

    /// Nil while the file is read.
    private(set) var result: Result?

    /// Saves first, so the file is safe whatever reading it here takes.
    func receive(_ providers: [NSItemProvider]) async {
        switch await SharedImport.receive(providers) {
        case .saved(let url):
            switch await HistoryFile.look(at: url) {
            case .ready(let glance): result = .ready(glance)
            case .later: result = .saved
            case .notWorkouts(let problem):
                SharedImport.clear()
                result = .notWorkouts(problem)
            }
        case .notExport: result = .notWorkouts(.unknownFormat)
        case .tooLarge: result = .tooLarge
        case .failed: result = .failed
        }
    }
}

/// How many workouts, which days and the best recent set of three lifts, so
/// the lifter knows it worked before they leave their old app. Then Done.
struct ShareCard: View {
    let status: ShareStatus
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                AppMark()
                VStack(spacing: 4) {
                    Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                if case .ready(let glance) = status.result {
                    if !glance.lifts.isEmpty { LiftsCard(lifts: glance.lifts) }
                    Text("They're in History next time you open Topset.")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 32)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color(uiColor: .systemGroupedBackground))
        .safeAreaBar(edge: .bottom) {
            Button(action: onDone) {
                Text("Done").font(.headline).frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .disabled(status.result == nil)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }

    private var title: LocalizedStringKey {
        switch status.result {
        case .ready(let glance): "^[\(glance.workouts) workout](inflect: true) ready"
        case .saved: "Your workouts are ready"
        case .notWorkouts(.noWorkoutSheet): "Export your workout log"
        case .notWorkouts: "Share a workout export"
        case .tooLarge: "Save this one to Files"
        case .failed: "Share it once more"
        case nil: "Reading your workouts"
        }
    }

    private var detail: LocalizedStringKey {
        switch status.result {
        case .ready(let glance) where glance.source == .csv: "\(glance.span)"
        case .ready(let glance): "\(glance.span) · \(glance.source.title)"
        case .saved: "They're in History next time you open Topset."
        case .notWorkouts(.noWorkoutSheet):
            "This file holds other data. In MacroFactor, choose Granular Export, then Workout Log."
        case .notWorkouts(.empty): "This one has no workouts with weight and reps in it yet."
        case .notWorkouts(.unknownFormat):
            "Topset reads exports from MacroFactor, Strong, Hevy and Fitbod, and any CSV with a row for each set."
        case .tooLarge: "Then choose it in Topset: You, Your data, Import history."
        case .failed: "Export it again, then share it to Topset."
        case nil: " "
        }
    }
}

/// Three lifts by their old app's names, each with its best recent set.
private struct LiftsCard: View {
    let lifts: [HistoryFile.Glance.Lift]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(lifts) { lift in
                if lift != lifts.first { Divider().padding(.leading, 16) }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        name(lift)
                        Spacer(minLength: 0)
                        best(lift)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        name(lift)
                        best(lift)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
    }

    private func name(_ lift: HistoryFile.Glance.Lift) -> some View { Text(verbatim: lift.name) }

    private func best(_ lift: HistoryFile.Glance.Lift) -> some View {
        Text(verbatim: lift.best).fontWeight(.semibold).monospacedDigit()
    }
}

/// Topset's icon, drawn, because the extension carries none of the app's pictures.
private struct AppMark: View {
    var body: some View {
        VStack(spacing: 3) {
            Capsule().fill(.blue).frame(width: 17, height: 8)
            Capsule().fill(.white).frame(width: 26, height: 8)
            Capsule().fill(.white).frame(width: 36, height: 8)
        }
        .frame(width: 60, height: 60)
        .background(.black, in: .rect(cornerRadius: 13, style: .continuous))
        .accessibilityHidden(true)
    }
}
