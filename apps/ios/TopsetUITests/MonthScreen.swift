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

    /// Whether any words on screen contain `text`.
    func says(_ text: String) -> Bool { nodes.contains { $0.label.localizedCaseInsensitiveContains(text) } }
}
