import Foundation
import Testing

@testable import HistoryFiles

@Suite("XML scanner")
struct XMLScannerTests {
    private func events(_ xml: String) throws -> [XMLScanner.Event] {
        var out: [XMLScanner.Event] = []
        try XMLScanner.scan(Data(xml.utf8)) { out.append($0) }
        return out
    }

    @Test("tags, attributes, self-closing tags and text in order; the declaration is skipped")
    func order() throws {
        let found = try events(#"<?xml version="1.0"?><row r="1"><c r="A1" t="s"/><v>12</v></row>"#)
        #expect(
            found == [
                .start("row", ["r": "1"]), .start("c", ["r": "A1", "t": "s"]), .end("c"), .start("v", [:]),
                .text("12"), .end("v"), .end("row"),
            ])
    }

    @Test("a namespace prefix leaves element names; attributes keep theirs")
    func prefixes() throws {
        let found = try events(#"<x:sheet name="Workout Log" r:id="rId2"/>"#)
        #expect(found.first == .start("sheet", ["name": "Workout Log", "r:id": "rId2"]))
    }

    @Test("entities, numeric references, CDATA, comments and a > inside a value")
    func escapes() throws {
        let found = try events(
            #"<t a="1 > 0">Push &amp; Pull &#8250; &#x2019; &bogus;</t><!-- note --><t><![CDATA[<raw>]]></t>"#)
        #expect(found.contains(.start("t", ["a": "1 > 0"])))
        #expect(found.contains(.text("Push & Pull › ’ &bogus;")))
        #expect(found.contains(.text("<raw>")))
        #expect(!found.contains { if case .text(let text) = $0 { text.contains("note") } else { false } })
    }

    @Test("a tag left open is broken")
    func broken() {
        #expect(throws: XMLScanner.Problem.broken) { try events("<row r=\"1\"><c") }
    }
}
