// A component in an `any` field of a list item (`tabs: [{title, child: any}]`) is a node, as one in an
// `any` prop is: the item decodes, and its component draws (react-lang renderNode draws any element).
#if os(macOS)
import AppKit
@testable import OpenUI
import SwiftUI
import XCTest

@MainActor enum LI {
    static var tabs: [String]?
    static var drawn: [String] = []
}

/// A tab: a title and any one entry.
@OpenUIModel(.inline)
struct LITab {
    var title: String
    var child: OpenUIEntry
}

/// A card: a title and any value, drawn.
@OpenUIModel(.inline)
struct LICard {
    var title: String
    var content: OpenUIValue
}

/// Tabs that draw every tab's entry.
@OpenUIName("Tabs")
@OpenUIComponent
struct LITabs: View {
    var tabs: [LITab]
    var body: some View {
        let _ = LI.tabs = tabs.map(\.title)
        VStack { ForEach(tabs.indices, id: \.self) { tabs[$0].child } }
    }
}

/// Cards that draw every card's content.
@OpenUIName("Cards")
@OpenUIComponent
struct LICards: View {
    var cards: [LICard]
    var body: some View {
        VStack { ForEach(cards.indices, id: \.self) { OpenUIRender(cards[$0].content) } }
    }
}

/// A label.
@OpenUIName("Label")
@OpenUIComponent
struct LILabel: View {
    var text: String
    var body: some View {
        let _ = LI.drawn.append(text)
        Text(text)
    }
}

@MainActor
final class ListItemChildrenTests: XCTestCase {
    static let library = OpenUILibrary(root: LITabs.self, components: [LITabs.self, LICards.self, LILabel.self])

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated { LI.tabs = nil; LI.drawn = [] }
    }

    func host(_ source: String) -> NSWindow {
        let session = OpenUISession(library: Self.library)
        session.update(source: source, isStreaming: false)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 390, height: 600), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = NSHostingView(rootView: OpenUIView(session: session).frame(width: 358))
        window.orderFront(nil)
        return window
    }

    func testAComponentInAListItemEntryDraws() {
        let w = host("""
            root = Tabs([{title: "A", child: a}, {title: "B", child: Label("b")}])
            a = Label("a")
            """)
        settle(until: { LI.drawn.contains("a") && LI.drawn.contains("b") })
        XCTAssertEqual(LI.tabs, ["A", "B"])
        XCTAssertTrue(LI.drawn.contains("a") && LI.drawn.contains("b"), "\(LI.drawn)")
        _ = w
    }

    func testAComponentInAListItemValueDrawsThroughOpenUIRender() {
        let w = host("""
            root = Cards([{title: "A", content: [Label("x"), "y"]}])
            """)
        settle(until: { LI.drawn.contains("x") })
        XCTAssertTrue(LI.drawn.contains("x"), "\(LI.drawn)")
        _ = w
    }
}
#endif
