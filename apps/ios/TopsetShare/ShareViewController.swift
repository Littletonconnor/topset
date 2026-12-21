import Activities
import SwiftUI
import UIKit

/// The share extension's entry point: Topset in another app's share sheet.
/// It saves the export to the App Group and says so; the app opens the import
/// the next time it comes to the front. The hand-off lives in
/// `Packages/TopsetKit/Sources/Activities/SharedImport.swift`.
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
        Task {
            status.outcome = await SharedImport.receive(providers)
        }
    }

    private func finish() {
        extensionContext?.completeRequest(returningItems: nil)
    }
}

@Observable
final class ShareStatus {
    var outcome: SharedImport.Outcome?
}

/// One line on what happened, and Done.
struct ShareCard: View {
    let status: ShareStatus
    let onDone: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(status.outcome == .saved ? Color.accentColor : Color.secondary)
                    .accessibilityHidden(true)
                Text(title).font(.title3.weight(.semibold)).multilineTextAlignment(.center)
                Text(detail).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("Topset")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: onDone).disabled(status.outcome == nil)
                }
            }
        }
    }

    private var symbol: String {
        switch status.outcome {
        case .saved: "checkmark.circle.fill"
        case .notExport, .tooLarge, .failed: "doc.badge.ellipsis"
        case nil: "square.and.arrow.down"
        }
    }

    private var title: LocalizedStringKey {
        switch status.outcome {
        case .saved: "Saved for Topset"
        case .notExport: "Share a workout export"
        case .tooLarge: "This export is too large"
        case .failed: "This couldn't be saved"
        case nil: "Saving…"
        }
    }

    private var detail: LocalizedStringKey {
        switch status.outcome {
        case .saved: "Open Topset to review the import."
        case .notExport: "Topset reads exports from MacroFactor, Strong, Hevy and Fitbod, as Excel or CSV files."
        case .tooLarge: "Save it to Files, then choose it in Topset › You › Your data › Import history."
        case .failed: "Export it again, then share it to Topset."
        case nil: " "
        }
    }
}
