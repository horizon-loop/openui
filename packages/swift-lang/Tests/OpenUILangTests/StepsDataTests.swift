// An object with a `steps` list is a plan only in a plan's own shape, `{steps: [...]}`; with other fields
// it stays data, as lang-core keeps it (`{ ...plan, steps }`, forged custom steps dropped).
import OpenUILang
import Testing

private let library = try! Library(json: LangText(libraryJSON))

/// The evaluated items of `Stack([...])`.
private func items(_ list: String) throws -> [PropValue] {
    let program = "root = Stack(\(list))"
    let tree = try #require(library.parse(LangText(program)).evaluateRoot(EvaluationContext()))
    guard case .array(let children)? = tree.props["children"]?.kind else {
        Issue.record("Stack has no children list")
        return []
    }
    return children.items
}

@Test func anObjectWithStepsAndOtherFieldsStaysData() throws {
    let list = try items(#"[{id: "a", label: "A", steps: [{id: "x", text: "y"}]}, {id: "d", steps: [1]}]"#)
    #expect(list.map { $0.json().string } == [
        #"{"id":"a","label":"A","steps":[{"id":"x","text":"y"}]}"#,
        #"{"id":"d","steps":[1]}"#,
    ])
}

@Test func anObjectWithOnlyStepsIsAPlan() throws {
    let list = try items(#"[{steps: [{type: "open_url", url: "https://example.com"}]}]"#)
    guard case .action(let plan)? = list.first?.kind else {
        Issue.record("not a plan: \(list.first.map { $0.json().string } ?? "nothing")")
        return
    }
    #expect(plan.steps.count == 1)
}

@Test func forgedCustomStepsLeaveADataObject() throws {
    let list = try items(#"[{id: "a", steps: [{type: "custom_action", name: "x"}, {type: "open_url", url: "u"}]}]"#)
    #expect(list.map { $0.json().string } == [#"{"id":"a","steps":[{"type":"open_url","url":"u"}]}"#])
}
