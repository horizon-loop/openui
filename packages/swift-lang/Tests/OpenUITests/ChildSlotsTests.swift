// `childrenAreComponents`: a child slot (OpenUIChild, OpenUIChildren, an OpenUIEntry field) is `anyOf`
// the library's components in the spec, as react-lang writes `z.lazy(() => z.union(refs))`; the
// signature still prints `any`. Without it the slot is `{}` (react-lang `z.any()`), as before.
@testable import OpenUI
import SwiftUI
import Testing

/// A box with one child, a list of children and tabs.
@OpenUIComponent struct SlotBox: View {
    var child: OpenUIChild?
    var items: OpenUIChildren?
    var tabs: [SlotTab]?
    var body: some View { child }
}

/// Text.
@OpenUIComponent struct SlotText: View {
    var text: String
    var body: some View { Text(text) }
}

/// A tab: a title and its content.
@OpenUIModel(.inline) struct SlotTab { var title: String; var content: OpenUIEntry }

@MainActor
@Suite struct ChildSlotsTests {
    static func library(childrenAreComponents: Bool) -> OpenUILibrary {
        OpenUILibrary(root: SlotBox.self, components: [SlotBox.self, SlotText.self], childrenAreComponents: childrenAreComponents)
    }

    /// `$defs.SlotBox.properties` as JSON text, by prop.
    static func props(_ library: OpenUILibrary) throws -> [String: String] {
        let spec = try OpenUIValue(json: library.specJSON)
        let props = try #require(spec[key: "schema"]?[key: "$defs"]?[key: "SlotBox"]?[key: "properties"])
        var out: [String: String] = [:]
        for name in ["child", "items", "tabs"] { out[name] = props[key: name]?.jsonString }
        return out
    }

    static let components = ##"{"anyOf":[{"$ref":"#/$defs/SlotBox"},{"$ref":"#/$defs/SlotText"}]}"##

    @Test func childSlotsAreTheLibrarysComponents() throws {
        let library = Self.library(childrenAreComponents: true)
        #expect(try Self.props(library) == [
            "child": Self.components,
            "items": #"{"type":"array","items":"# + Self.components + "}",
            "tabs": #"{"type":"array","items":{"type":"object","properties":{"title":{"type":"string"},"content":"# + Self.components + #"},"required":["title","content"],"additionalProperties":false}}"#,
        ])
        let spec = try OpenUIValue(json: library.specJSON)
        #expect(spec[key: "components"]?[key: "SlotBox"]?[key: "signature"] ==
            .string("SlotBox(child?: any, items?: any[], tabs?: {title: string, content: any}[])"))

        // The parser reports text in a child slot, and keeps a component there.
        let result = library.storage.parser.parse(LangText(#"root = SlotBox("hi", [t, "x"], [{title: "A", content: 1}])"# + "\nt = SlotText(\"t\")"))
        #expect(result.meta.errors.map { "\($0.code.rawValue) \($0.path ?? "")" } ==
            ["type-mismatch /child", "type-mismatch /items/1", "type-mismatch /tabs/0/content"])
    }

    @Test func childSlotsAreAnyByDefault() throws {
        let library = Self.library(childrenAreComponents: false)
        #expect(try Self.props(library) == [
            "child": "{}",
            "items": #"{"type":"array","items":{}}"#,
            "tabs": #"{"type":"array","items":{"type":"object","properties":{"title":{"type":"string"},"content":{}},"required":["title","content"],"additionalProperties":false}}"#,
        ])
        let result = library.storage.parser.parse(LangText(#"root = SlotBox("hi", [t, "x"], [{title: "A", content: 1}])"# + "\nt = SlotText(\"t\")"))
        #expect(result.meta.errors.isEmpty)
    }

    @Test func extendKeepsTheOption() throws {
        let library = OpenUILibrary(root: SlotBox.self, components: [SlotBox.self], childrenAreComponents: true)
            .extend(components: [SlotText.self])
        #expect(try Self.props(library)["child"] == Self.components)
    }
}
