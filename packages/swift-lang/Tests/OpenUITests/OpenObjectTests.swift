// An open object (`OpenUIOpenObject<Known>`, zod `z.looseObject`): the spec writes its known fields with
// `additionalProperties: {}` and the signature prints them; a decoded value keeps every other field.
#if os(macOS)
import AppKit
@testable import OpenUI
import SwiftUI
import XCTest

@MainActor enum OO {
    static var rows: [OpenUIOpenObject<OORow>]?
}

/// A row: its id, and any cells.
@OpenUIModel(.inline)
struct OORow: Equatable {
    var id: String
}

/// A data grid.
@OpenUIName("Grid")
@OpenUIComponent
struct OOGrid: View {
    var rows: [OpenUIOpenObject<OORow>]
    var body: some View {
        let _ = OO.rows = rows
        Text("grid")
    }
}

@MainActor
final class OpenObjectTests: XCTestCase {
    static let library = OpenUILibrary(root: OOGrid.self, components: [OOGrid.self])

    func testTheSpecWritesAnOpenObject() throws {
        let spec = try OpenUIValue(json: Self.library.specJSON)
        XCTAssertEqual(spec[key: "components"]?[key: "Grid"]?[key: "signature"], .string("Grid(rows: {id: string}[])"))
        XCTAssertEqual(spec[key: "schema"]?[key: "$defs"]?[key: "Grid"]?[key: "properties"]?[key: "rows"]?.jsonString,
                       #"{"type":"array","items":{"type":"object","properties":{"id":{"type":"string"}},"required":["id"],"additionalProperties":{}}}"#)
    }

    func testARowKeepsItsOtherFields() {
        OO.rows = nil
        var errors: [OpenUIError] = []
        let session = OpenUISession(library: Self.library, onError: { errors = $0 })
        session.update(source: #"root = Grid([{id: "a", price: 3, name: "Tea"}, {price: 1}])"#, isStreaming: false)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 390, height: 600), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = NSHostingView(rootView: OpenUIView(session: session).frame(width: 358))
        window.orderFront(nil)
        settle(until: { OO.rows != nil })
        XCTAssertEqual(OO.rows?.map(\.id), ["a"])
        XCTAssertEqual(OO.rows?.first?.fields["price"], .number(3))
        XCTAssertEqual(OO.rows?.first?.fields["name"], .string("Tea"))
        XCTAssertEqual(OO.rows?.first?.openUIValue.jsonString, #"{"id":"a","price":3,"name":"Tea"}"#)
        XCTAssertEqual(errors.map(\.code), [.missingRequired])  // the row with no id
        _ = window
    }
}
#endif
