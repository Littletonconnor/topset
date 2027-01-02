import XCTest

/// Everything on screen at one moment, read in one go.
@MainActor
struct MonthScreen {
    struct Node {
        let label: String
        let value: String
        let kind: XCUIElement.ElementType
        let frame: CGRect
        let isEnabled: Bool
        let isSelected: Bool

        var point: CGPoint { CGPoint(x: frame.midX, y: frame.midY) }
    }

    let nodes: [Node]

    init(_ app: XCUIApplication) {
        guard let root = try? app.snapshot() else {
            nodes = []
            return
        }
        var stack: [any XCUIElementSnapshot] = [root]
        var found: [Node] = []
        let screen = root.frame.insetBy(dx: 0, dy: 30)
        while let node = stack.popLast() {
            stack.append(contentsOf: node.children.reversed())
            let frame = node.frame
            guard frame.width > 4, frame.height > 4, screen.contains(CGPoint(x: frame.midX, y: frame.midY)) else {
                continue
            }
            found.append(
                Node(
                    label: node.label, value: node.value as? String ?? "", kind: node.elementType, frame: frame,
                    isEnabled: node.isEnabled, isSelected: node.isSelected))
        }
        nodes = found
    }

    /// All of it as text, to tell whether anything changed.
    var picture: String {
        nodes.map { node in
            "\(node.label)|\(node.value)|\(Int(node.frame.minX)),\(Int(node.frame.minY))|\(node.isSelected)|\(node.isEnabled)"
        }
        .joined(separator: "\n")
    }

    var words: String { nodes.filter { $0.kind == .staticText }.map(\.label).joined(separator: "|") }

    private static let controls: Set<XCUIElement.ElementType> = [
        .button, .cell, .link, .switch, .textField, .segmentedControl, .menuItem, .other,
    ]

    /// The last control whose words start with `words`: what is drawn on top reads last.
    func control(_ words: String) -> Node? {
        let match = nodes.filter {
            Self.controls.contains($0.kind) && $0.isEnabled && $0.label.hasPrefix(words)
        }
        return match.last { $0.kind == .button } ?? match.last
            ?? nodes.last { $0.kind == .staticText && $0.label.hasPrefix(words) }
    }

    func button(_ words: String) -> Node? {
        nodes.last { $0.kind == .button && $0.isEnabled && $0.label.hasPrefix(words) }
    }

    /// Where the tab bar is, while one shows.
    var tabBar: CGRect? { nodes.first { $0.kind == .tabBar }?.frame }

    /// Where a page stops being free to tap: the tab bar, or Today's Start pinned over it.
    func floor(for node: Node) -> CGFloat? {
        guard let bar = tabBar else { return nil }
        let start = nodes.last {
            $0.kind == .button && $0.label.hasPrefix("Start") && $0.label != node.label
                && $0.frame.minX < 40 && abs($0.frame.maxY - bar.minY) < 30
        }
        return min(bar.minY, start?.frame.minY ?? bar.minY)
    }

    func isTab(_ node: Node) -> Bool {
        ["Today", "Train", "History", "You"].contains(node.label) && tabBar?.contains(node.point) == true
    }

    func isInTitleBar(_ node: Node) -> Bool {
        nodes.contains { $0.kind == .navigationBar && $0.frame.contains(node.point) }
    }

    /// The set to log next: its check, the first on the page.
    var check: Node? {
        nodes.first { $0.kind == .button && $0.isEnabled && $0.label.hasPrefix("Log ") }
            ?? button("Stop and log")
    }

    /// The keypad's own Log, beside the key that hides it. Not there until there is something to log.
    var keypadLog: Node? {
        guard let hide = button("Hide keypad") else { return nil }
        // Left of Hide: a set's own check can lie at the same height, under the keypad.
        return nodes.last {
            $0.kind == .button && $0.isEnabled && $0.label.hasPrefix("Log") && abs($0.point.y - hide.point.y) < 12
                && $0.frame.maxX <= hide.frame.minX
        }
    }

    /// A key of the keypad.
    func key(_ digit: Character) -> Node? {
        guard let hide = button("Hide keypad") else { return nil }
        return nodes.last { $0.kind == .button && $0.label == String(digit) && $0.point.y > hide.point.y }
    }

    /// The field on the row that says `title`.
    func field(besides title: String) -> Node? {
        guard let row = nodes.last(where: { $0.kind == .staticText && $0.label == title }) else { return nil }
        return nodes.last { $0.kind == .textField && abs($0.point.y - row.point.y) < 14 }
    }

    /// Whether any words on screen contain `text`.
    func says(_ text: String) -> Bool { nodes.contains { $0.label.localizedCaseInsensitiveContains(text) } }
}
