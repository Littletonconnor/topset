import XCTest

/// One thing on a screen that a person could tap, found in one accessibility
/// snapshot and tapped by where it sits, so a fresh launch of the same seeded
/// lifter finds it in the same place without querying for it again.
struct TourTarget {
    let kind: String
    let label: String
    let point: CGPoint

    /// What the tour remembers having tapped: the name, or the spot when
    /// there is none.
    var key: String { label.isEmpty ? "\(kind)@\(Int(point.x)),\(Int(point.y))" : kind + label }

    /// Kinds of element a person taps.
    private static let tappable: Set<XCUIElement.ElementType> = [.button, .cell, .link, .switch, .textField]

    /// Labels the tour leaves alone: going back reopens the screen it is
    /// on, and Apple's sign-in sheet waits on an account the simulator lacks.
    private static let skipped: Set<String> = ["Back", "Sign in with Apple", "Continue with Apple"]

    /// Everything tappable that shows on screen, above the tab bar and
    /// below the status bar, one per spot.
    @MainActor
    static func all(in app: XCUIApplication) -> [TourTarget] {
        guard let root = try? app.snapshot() else { return [] }
        let nodes = flatten(root)
        let bars = nodes.filter { $0.elementType == .tabBar }.map(\.frame)
        let screen = root.frame.insetBy(dx: 0, dy: 54)
        var found: [TourTarget] = []
        for node in nodes where tappable.contains(node.elementType) && node.isEnabled {
            let point = CGPoint(x: node.frame.midX, y: node.frame.midY)
            let label = node.label.isEmpty ? node.identifier : node.label
            guard node.frame.width > 4, screen.contains(point), !bars.contains(where: { $0.contains(point) }),
                !skipped.contains(label)
            else { continue }
            let target = TourTarget(kind: name(of: node.elementType), label: label, point: point)
            // A list row and the button inside it share a spot: keep the one that has a name.
            if let same = found.firstIndex(where: { hypot($0.point.x - point.x, $0.point.y - point.y) < 8 }) {
                if found[same].label.isEmpty, !label.isEmpty { found[same] = target }
                continue
            }
            found.append(target)
        }
        return found
    }

    /// The screen's words and controls, one line each, top to bottom: what
    /// the CI log prints beside each screenshot, so the next flow can name
    /// what to tap.
    @MainActor
    static func describe(_ app: XCUIApplication) -> String {
        guard let root = try? app.snapshot() else { return "(no snapshot)" }
        let shown: Set<XCUIElement.ElementType> = tappable.union([.staticText, .navigationBar, .tabBar, .alert])
        return flatten(root)
            .filter { shown.contains($0.elementType) && root.frame.intersects($0.frame) }
            .prefix(160)
            .map { node in
                let frame = node.frame.integral
                let id = node.identifier.isEmpty ? "" : " #\(node.identifier)"
                return "\(name(of: node.elementType)) \"\(node.label)\"\(id) @\(Int(frame.minX)),\(Int(frame.minY))"
                    + " \(Int(frame.width))x\(Int(frame.height))"
            }
            .joined(separator: "\n")
    }

    /// The visible words, joined: two screens with the same words have not
    /// scrolled.
    @MainActor
    static func signature(_ app: XCUIApplication) -> String {
        guard let root = try? app.snapshot() else { return "" }
        return flatten(root)
            .filter { $0.elementType == .staticText && root.frame.intersects($0.frame) }
            .map(\.label)
            .joined(separator: "|")
    }

    /// Every element under `root`, depth first, in the order they read.
    @MainActor
    private static func flatten(_ root: any XCUIElementSnapshot) -> [any XCUIElementSnapshot] {
        var stack: [any XCUIElementSnapshot] = [root]
        var nodes: [any XCUIElementSnapshot] = []
        while let node = stack.popLast() {
            nodes.append(node)
            stack.append(contentsOf: node.children.reversed())
        }
        return nodes
    }

    private static func name(of type: XCUIElement.ElementType) -> String {
        switch type {
        case .button: "button"
        case .cell: "cell"
        case .link: "link"
        case .switch: "switch"
        case .textField: "field"
        case .staticText: "text"
        case .navigationBar: "navbar"
        case .tabBar: "tabbar"
        case .alert: "alert"
        default: "other"
        }
    }
}
