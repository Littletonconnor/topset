import CoreGraphics
import Foundation

// What the UI tests drive a running app with. They only compile on Linux; nothing here ever runs.

@MainActor
public protocol XCUIElementAttributes {
    var identifier: String { get }
    var frame: CGRect { get }
    var value: Any? { get }
    var title: String { get }
    var label: String { get }
    var elementType: XCUIElement.ElementType { get }
    var isEnabled: Bool { get }
    var isSelected: Bool { get }
    var placeholderValue: String? { get }
}

@MainActor
public protocol XCUIElementSnapshot: XCUIElementAttributes {
    var children: [any XCUIElementSnapshot] { get }
}

@MainActor
public protocol XCUIElementTypeQueryProvider {
    func descendants(matching type: XCUIElement.ElementType) -> XCUIElementQuery
}

extension XCUIElementTypeQueryProvider {
    public var firstMatch: XCUIElement { XCUIElement() }
    public var alerts: XCUIElementQuery { descendants(matching: .alert) }
    public var buttons: XCUIElementQuery { descendants(matching: .button) }
    public var cells: XCUIElementQuery { descendants(matching: .cell) }
    public var collectionViews: XCUIElementQuery { descendants(matching: .collectionView) }
    public var datePickers: XCUIElementQuery { descendants(matching: .datePicker) }
    public var images: XCUIElementQuery { descendants(matching: .image) }
    public var keyboards: XCUIElementQuery { descendants(matching: .keyboard) }
    public var keys: XCUIElementQuery { descendants(matching: .key) }
    public var links: XCUIElementQuery { descendants(matching: .link) }
    public var menuItems: XCUIElementQuery { descendants(matching: .menuItem) }
    public var navigationBars: XCUIElementQuery { descendants(matching: .navigationBar) }
    public var otherElements: XCUIElementQuery { descendants(matching: .other) }
    public var pickerWheels: XCUIElementQuery { descendants(matching: .pickerWheel) }
    public var scrollViews: XCUIElementQuery { descendants(matching: .scrollView) }
    public var searchFields: XCUIElementQuery { descendants(matching: .searchField) }
    public var secureTextFields: XCUIElementQuery { descendants(matching: .secureTextField) }
    public var segmentedControls: XCUIElementQuery { descendants(matching: .segmentedControl) }
    public var sheets: XCUIElementQuery { descendants(matching: .sheet) }
    public var sliders: XCUIElementQuery { descendants(matching: .slider) }
    public var staticTexts: XCUIElementQuery { descendants(matching: .staticText) }
    public var steppers: XCUIElementQuery { descendants(matching: .stepper) }
    public var switches: XCUIElementQuery { descendants(matching: .switch) }
    public var tabBars: XCUIElementQuery { descendants(matching: .tabBar) }
    public var tables: XCUIElementQuery { descendants(matching: .table) }
    public var textFields: XCUIElementQuery { descendants(matching: .textField) }
    public var textViews: XCUIElementQuery { descendants(matching: .textView) }
    public var windows: XCUIElementQuery { descendants(matching: .window) }
}

@MainActor
public final class XCUIElementQuery: XCUIElementTypeQueryProvider {
    init() {}
    public var count: Int { 0 }
    public var element: XCUIElement { XCUIElement() }
    public var allElementsBoundByIndex: [XCUIElement] { [] }
    public var allElementsBoundByAccessibilityElement: [XCUIElement] { [] }
    public subscript(key: String) -> XCUIElement { XCUIElement() }
    public func element(boundBy index: Int) -> XCUIElement { XCUIElement() }
    public func element(matching predicate: NSPredicate) -> XCUIElement { XCUIElement() }
    public func element(matching type: XCUIElement.ElementType, identifier: String?) -> XCUIElement { XCUIElement() }
    public func matching(_ predicate: NSPredicate) -> XCUIElementQuery { self }
    public func matching(identifier: String) -> XCUIElementQuery { self }
    public func matching(_ type: XCUIElement.ElementType, identifier: String?) -> XCUIElementQuery { self }
    public func containing(_ predicate: NSPredicate) -> XCUIElementQuery { self }
    public func containing(_ type: XCUIElement.ElementType, identifier: String?) -> XCUIElementQuery { self }
    public func children(matching type: XCUIElement.ElementType) -> XCUIElementQuery { self }
    public func descendants(matching type: XCUIElement.ElementType) -> XCUIElementQuery { self }
}

@MainActor
public class XCUIElement: XCUIElementTypeQueryProvider, XCUIElementAttributes, XCUIScreenshotProviding {
    public enum ElementType: UInt, Sendable {
        case any, other, application, group, window, sheet, drawer, alert, dialog, button, radioButton, radioGroup
        case checkBox, disclosureTriangle, popUpButton, comboBox, menuButton, toolbarButton, popover, keyboard, key
        case navigationBar, tabBar, tabGroup, toolbar, statusBar, table, tableRow, tableColumn, outline, outlineRow
        case browser, collectionView, slider, pageIndicator, progressIndicator, activityIndicator, segmentedControl
        case picker, pickerWheel, `switch`, toggle, link, image, icon, searchField, scrollView, scrollBar, staticText
        case textField, secureTextField, datePicker, textView, menu, menuItem, menuBar, menuBarItem, map, webView
        case incrementArrow, decrementArrow, timeline, ratingIndicator, valueIndicator, splitGroup, splitter
        case relevanceIndicator, colorWell, helpTag, matte, dockItem, ruler, rulerMarker, grid, levelIndicator, cell
        case layoutArea, layoutItem, handle, stepper, tab, touchBar, statusItem
    }

    init() {}
    public var exists: Bool { false }
    public var isHittable: Bool { false }
    public var identifier: String { "" }
    public var frame: CGRect { .zero }
    public var value: Any? { nil }
    public var title: String { "" }
    public var label: String { "" }
    public var elementType: ElementType { .any }
    public var isEnabled: Bool { false }
    public var isSelected: Bool { false }
    public var placeholderValue: String? { nil }

    public func waitForExistence(timeout: TimeInterval) -> Bool { false }
    public func waitForNonExistence(withTimeout timeout: TimeInterval) -> Bool { false }
    public func descendants(matching type: ElementType) -> XCUIElementQuery { XCUIElementQuery() }
    public func children(matching type: ElementType) -> XCUIElementQuery { XCUIElementQuery() }
    public func coordinate(withNormalizedOffset offset: CGVector) -> XCUICoordinate { XCUICoordinate() }
    public func snapshot() throws -> any XCUIElementSnapshot { throw CancellationError() }
    public func screenshot() -> XCUIScreenshot { XCUIScreenshot() }

    public func tap() {}
    public func doubleTap() {}
    public func press(forDuration duration: TimeInterval) {}
    public func press(forDuration duration: TimeInterval, thenDragTo other: XCUIElement) {}
    public func typeText(_ text: String) {}
    public func swipeUp(velocity: XCUIGestureVelocity = .default) {}
    public func swipeDown(velocity: XCUIGestureVelocity = .default) {}
    public func swipeLeft(velocity: XCUIGestureVelocity = .default) {}
    public func swipeRight(velocity: XCUIGestureVelocity = .default) {}
    public func adjust(toPickerWheelValue value: String) {}
    public func adjust(toNormalizedSliderPosition position: CGFloat) {}
}

public struct XCUIGestureVelocity: ExpressibleByFloatLiteral, Sendable {
    public static let `default` = Self(floatLiteral: 1)
    public static let slow = Self(floatLiteral: 0.5)
    public static let fast = Self(floatLiteral: 2)
    let rawValue: Double
    public init(floatLiteral value: Double) { rawValue = value }
    public init(_ value: CGFloat) { rawValue = value }
}

@MainActor
public final class XCUICoordinate {
    init() {}
    public var screenPoint: CGPoint { .zero }
    public func withOffset(_ offset: CGVector) -> XCUICoordinate { self }
    public func tap() {}
    public func doubleTap() {}
    public func press(forDuration duration: TimeInterval) {}
    public func press(forDuration duration: TimeInterval, thenDragTo other: XCUICoordinate) {}
    public func press(
        forDuration duration: TimeInterval, thenDragTo other: XCUICoordinate,
        withVelocity velocity: XCUIGestureVelocity,
        thenHoldForDuration hold: TimeInterval
    ) {}
}

extension NSPredicate {
    /// Linux's Foundation has no predicates in words, and marks its own as missing.
    public convenience init(format: String, _ values: any CVarArg...) { self.init(value: false) }
}
